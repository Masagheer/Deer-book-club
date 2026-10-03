import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_new_bookclub.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:table_calendar/table_calendar.dart';
import 'bookclubs_page.dart';
import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
import 'package:deer_bookclub_app/widgets/buttons/plus_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/checkbox.dart';
import 'package:deer_bookclub_app/widgets/tiles/settings_list_item.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card_horizontal.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_popup.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';

class BookclubSettingsPage extends StatefulWidget{
  final String bookclubId;

  const BookclubSettingsPage({
    required this.bookclubId,
    super.key,
  });

  @override
  State<BookclubSettingsPage> createState() => _BookclubSettingsPage();
}

class _BookclubSettingsPage extends State<BookclubSettingsPage>{
  final LocalStorageService _localStorage = LocalStorageService();

  int ruleCount = 1;
  static const int maxRules = 7;
  int pendingRequestCount = 0;

  bool changesDetected = false;
  bool isLoadingBookclub = true;

  final nameController = TextEditingController();
  final bioController = TextEditingController();

  String? originalName;
  String? originalBio;
  String? bookclubImageUrl;
  bool? originalRulesEnabled;
  
  File? selectedBookclubImage;
  String? originalImageUrl;

  bool? rulesEnabled;

  // rules list
  List<String> rules = [];
  List<String> originalRules = [];
  List<bool> ruleValidation = [];
  List<TextEditingController> ruleControllers = [];

  @override
  void initState() {
    super.initState();
    loadPendingCount();

    nameController.addListener(_checkForChanges);
    bioController.addListener(_checkForChanges);

    loadBookclub();
  }

  Future<void> loadPendingCount() async {
    try {
      final rows = await Supabase.instance.client.rpc(
        'get_pending_join_requests',
        params: {'p_bookclub_id': widget.bookclubId},
      );
      if (!mounted) return;
      setState(() => pendingRequestCount = (rows as List).length);
    } catch (error) {
      debugPrint('PENDING COUNT ERROR: $error');
    }
  }

  void _checkForChanges() {
    if (isLoadingBookclub) {
      return;
    }

    final currentName = nameController.text.trim();
    final currentBio = bioController.text.trim();

    final currentRules = rules
      .map((rule) => rule.trim())
      .where((rule) => rule.isNotEmpty)
      .toList();
    
    final rulesChanged = !listEquals(currentRules, originalRules);

    final hasRuleValidationError = ruleValidation.contains(false);

    final newChangesDetected =
        currentName != originalName ||
        currentBio != originalBio ||
        rulesChanged ||
        rulesEnabled != originalRulesEnabled ||
        selectedBookclubImage != null;

    final finalChangesDetected =
        newChangesDetected && !hasRuleValidationError;

    if (changesDetected != finalChangesDetected) {
      setState(() {
        changesDetected = finalChangesDetected;
      });
    }

    // setState(() {
    //   changesDetected =
    //       currentName != originalName ||
    //       currentBio != originalBio ||
    //       rulesChanged ||
    //       rulesEnabled != originalRulesEnabled ||
    //       !listEquals(rules, originalRules) ||
    //       selectedBookclubImage != null;

    //       // If there is a validation error,
    //       // don't allow the checkmark to appear.
    //       if (hasRuleValidationError) {
    //         changesDetected = false;
    //       }
    // });

    print(
      'BOOKCLUB CHANGES: '
      'name=${currentName != originalName}, '
      'bio=${currentBio != originalBio},'
      'rulesChanged=${rulesEnabled != originalRulesEnabled}, '
      'rulesEnabled=$rulesEnabled, '
      'originalRulesEnabled=$originalRulesEnabled',
    );
  }

  Future<void> loadBookclub() async {
    try {
      final bookclub = await Supabase.instance.client
          .from('bookclubs')
          .select('name, bio, image_url, rules_enabled, rules')
          .eq('id', widget.bookclubId)
          .single();

      final loadedName = bookclub['name'] as String? ?? '';
      final loadedBio = bookclub['bio'] as String? ?? '';
      final loadedImageUrl = bookclub['image_url'] as String?;
      final loadedRulesEnabled = bookclub['rules_enabled'] as bool?;
      final loadedRules = List<String>.from(bookclub['rules'] ?? []);

      print('BOOKCLUB LOADED: $bookclub');

      // get data from the supabase database
      originalName = loadedName;
      originalBio = loadedBio;
      originalImageUrl = _cacheBust(loadedImageUrl);
      originalRulesEnabled = loadedRulesEnabled;

      originalRules = List<String>.from(loadedRules);
      rules = List<String>.from(loadedRules);

      ruleControllers = rules
        .map((rule) => TextEditingController(text: rule))
        .toList();

      ruleValidation = List.generate(
        rules.length,
        (_) => true,
      );

      selectedBookclubImage = null;
      
      // add it to the fields as default (field should already have name and bio / toggle should be on immedietly etc.)
      nameController.text = loadedName;
      bioController.text = loadedBio;

      bookclubImageUrl = loadedImageUrl;
      rulesEnabled = loadedRulesEnabled;

      if (mounted) {
        setState(() {
          changesDetected = false;
          isLoadingBookclub = false;
        });
      }
    } catch (error) {
      print('BOOKCLUB LOAD ERROR: $error');

      if (mounted) {
        setState(() {
          isLoadingBookclub = false;
        });
      }
    }
  }

  Future<void> _saveChanges() async {
    final online = await NetworkGuard.ensureOnline(context, message: 'You\'re not connected to the internet.');
    if (!online) {
      return;
    }

    try {
      final updates = {
        'name': nameController.text.trim(),
        'bio': bioController.text.trim(),
        'rules_enabled': rulesEnabled,
        'rules': rules,
      };

      String? imageUrl;

      if (selectedBookclubImage != null) {
        final filePath =
            '${widget.bookclubId}/${DateTime.now().millisecondsSinceEpoch}.jpg';

        await Supabase.instance.client.storage
            .from('bookclub-images')
            .upload(
              filePath,
              selectedBookclubImage!,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            );

        imageUrl = Supabase.instance.client.storage
            .from('bookclub-images')
            .getPublicUrl(filePath);

        updates['image_url'] = imageUrl;
      }

      print('SAVING BOOKCLUB: $updates');

      await Supabase.instance.client
          .from('bookclubs')
          .update(updates)
          .eq('id', widget.bookclubId);

      print('BOOKCLUB SAVED');

      final savedBookclub = {
        'id': widget.bookclubId,
        'name': nameController.text.trim(),
        'bio': bioController.text.trim(),
        'image_url': imageUrl ?? bookclubImageUrl ?? '',
        'owner_id': '',
        'created_at': DateTime.now().toIso8601String(),
        'rules_enabled': rulesEnabled ?? false,
        'rules': rules,
        'member_count': 0,
        'can_edit': true,
      };

      await _localStorage.saveBookclub(widget.bookclubId, savedBookclub);

      if (selectedBookclubImage != null) {
        await _localStorage.saveBookclubImage(widget.bookclubId, selectedBookclubImage!);
      }

      if (!mounted) return;

      setState(() {
        originalName = nameController.text.trim();
        originalBio = bioController.text.trim();
        if (imageUrl != null) {
          bookclubImageUrl = imageUrl;
          originalImageUrl = _cacheBust(imageUrl);
        }
        originalRulesEnabled = rulesEnabled;
        selectedBookclubImage = null;
        changesDetected = false;
      });

      Navigator.pop(context, 'updated');
    } on StorageException catch (error) {
      debugPrint('Failed to upload bookclub image: ${error.message}');
    } on PostgrestException catch (error) {
      debugPrint('Failed to save bookclub: ${error.message}');
    } catch (error) {
      debugPrint('ERROR SAVING BOOKCLUB: $error');
    }
  }

  Future<void> deleteBookclub(String bookclubId) async {
    final online = await NetworkGuard.ensureOnline(context, message: 'You\'re not connected to the internet.');
    if (!online) {
      return;
    }

    final response = await Supabase.instance.client.functions.invoke(
      'delete-bookclub',
      body: {
        'bookclubId': bookclubId,
      },
    );

    if (response.status != 200) {
      throw Exception(
        response.data?['error'] ?? 'Failed to delete bookclub',
      );
    }

    await _localStorage.deleteBookclub(bookclubId);

    if (!mounted) return;
  }

  String _cacheBust(String? url) {
    if (url == null || url.isEmpty) return url ?? '';

    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}v=${DateTime.now().millisecondsSinceEpoch}';
  }

  // ================================================================
  // DELETE BOOKCLUB POPUP
  // ================================================================

  void showDeleteBookclubPopup(BuildContext context) {
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return BookclubLeavePopup(
          imageUrl: bookclubImageUrl,
          question:
              "Are you sure you wanna delete this bookclub?",
          firstButtonText: "Delete Bookclub",
          secondButtonText: "Cancel",
          firstButtonOnPressed: () async {
            try{
              await deleteBookclub(widget.bookclubId);
              Navigator.push(context, MaterialPageRoute(builder: ((context) => BookclubPage())));
            } catch (error){
              debugPrint('failed to delete bookclub because of ${error}');
            }
          },
          secondButtonOnPressed: () {
            Navigator.pop(context);
          },
        );
      },
    );
  }

  @override
  void dispose() {
    nameController.removeListener(_checkForChanges);
    bioController.removeListener(_checkForChanges);

    nameController.dispose();
    bioController.dispose();

    for (final controller in ruleControllers) {
      controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 53,),
                  BookclubImagePicker(
                    imageWidth: 130,
                    editIconWidth: 30,
                    imageUrl: originalImageUrl,
                    onImageSelected: (image) {
                      setState(() {
                        selectedBookclubImage = image;
                        changesDetected = true;
                      });
                    },
                  ),
                  SizedBox(height: 40,),
                  CollapsibleField(
                    title: "Basic Info",
                    type: "Arrow",
                    child: Column(
                      children: [
                        CustomInputField(
                          label: "Bookclub Name",
                          textController: nameController,
                          ),
                        SizedBox(height: 20,),
                        CustomTextareaField(
                          label: "Bookclub Bio(optional)", 
                          maxLength: 60,
                          height: 100,
                          controller: bioController,
                        ),
                      ],
                    ),
                  ),
                  CollapsibleField(
                    title: "Bookclub Rules",
                    type: "Toggle",
                    toggleState: originalRulesEnabled,
                    onToggleChanged: (value) {
                      rulesEnabled = value;
                      // _checkForChanges();
                      setState(() {
                        rulesEnabled = value;

                        if (value && rules.isEmpty){
                          rules.add('');
                        }
                      });

                      _checkForChanges();
                    },
                    child: Column(
                      children: [
                        SizedBox(height: 10,),
                        Column(
                          children: [
                            for (int i = 0; i < rules.length; i++)
                              Column(
                                children: [
                                  const SizedBox(height: 10),

                                  PlainInputField(
                                    placeholder: "Rule",
                                    controller: ruleControllers[i],

                                    onChanged: (value) {
                                      rules[i] = value;
                                      _checkForChanges();
                                    },

                                    onValidationChanged: (isValid) {
                                      if (i < ruleValidation.length) {
                                        ruleValidation[i] = isValid;
                                        _checkForChanges();
                                      }
                                    },

                                    onClose: () {
                                      final controllerToDispose = ruleControllers[i];

                                      setState(() {
                                        rules.removeAt(i);
                                        ruleControllers.removeAt(i);
                                        ruleValidation.removeAt(i);
                                      });

                                      WidgetsBinding.instance.addPostFrameCallback((_) {
                                        controllerToDispose.dispose();
                                      });

                                      _checkForChanges();
                                    },
                                  ),
                                ],
                              ),
                          ],
                        ),
                        SizedBox(height: 20,),
                        GestureDetector(
                          onTap: (){
                            setState(() {
                              if (rules.length >= maxRules){
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('You can have up to 7 rules per bookclub.'),
                                  ),
                                );
                                return;
                              }
                              ruleCount++;
                              rules.add('');
                              ruleControllers.add(TextEditingController());
                              ruleValidation.add(true);
                            });
                            _checkForChanges();
                          },
                          child: PlusCircle(size: 30,),
                        ),
                        SizedBox(height: 20,),
                      ],
                    ),
                  ),
                  // SettingsListItem(
                  //   title: "Create Announcement",
                  //   onPressed: (){
                  //     // Navigator.push(context, 
                  //     //   MaterialPageRoute(builder: 
                  //     //     (context) => AnnouncementsPage()));
                  //   },
                  // ),
                  // SettingsListItem(
                  //   title: "Create Book Poll",
                  //   onPressed: (){
                  //     Navigator.push(
                  //       context, MaterialPageRoute(
                  //         builder: (context) => CreateBookPollPage()));
                  //   },
                  // ),
                  SettingsListItem(
                    title: "Manage Members",
                    onPressed: (){
                      Navigator.push(context, 
                      MaterialPageRoute(builder: (context) => ManageMembersPage()));
                    },
                  ),
                  // SettingsListItem(
                  //   title: "Invite Members via Link",
                  //   onPressed: (){
                  //     ScaffoldMessenger.of(context).showSnackBar(
                  //       SnackBar(
                  //         content: Text("Copied",
                  //         style: GoogleFonts.figtree(
                  //           color: Colors.white,
                  //         ),
                  //         ),
                  //         backgroundColor: Color(0xFFE74265),
                  //       )
                  //     );
                  //   },
                  // ),
                  SettingsListItem(
                    title: "Pending Requests",
                    type: "Notification",
                    count: pendingRequestCount,
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              PendingRequestsPage(bookclubId: widget.bookclubId),
                        ),
                      );
                      await loadPendingCount(); // badge updates after you approve/deny
                    },
                  ),
                  // SettingsListItem(
                  //   title: "Add Previous Books",
                  //   type: "Plus",
                  //   onPressed: (){},
                  // ),
                  // SettingsListItem(
                  //   title: "Upload Custom Stickers",
                  //   type: "Plus",
                  //   onPressed: (){},
                  // ),
                  CollapsibleField(
                    title: "Advanced Settings",
                    type: "Arrow",
                    child: Column(
                      children: [
                        // CheckBox(
                        //   title: "Have Only One Active Book at a time",
                        //   desc: "The bookclub must finish a book before moving to another one so you can’t have more than one being read at the same time.",
                        //   checked: true,
                        //   ),
                        CheckBox(
                          title: "Mark current book as DNF",
                          desc: "If not everyone has finished the book, mark it as DNF and will not be counted towards the bookclub’s reading history.",
                        ),
                        CheckBox(
                          title: "Mark current book as Finished",
                          desc: "If not everyone has finished the book, mark it as Finished and will be counted towards the bookclub’s reading history.",
                        ),
                        SizedBox(height: 20,),
                        // CustomTextareaField(
                        //   label: "Add Note(optional)", 
                        //   maxLength: 60,
                        //   height: 100,
                        //   controller: TextEditingController(),
                        // ),
                      ],
                    ),
                  ),

                  Footer(
                    description: "Deleting the Bookclub will delete everything including \nthe books, book progress, the members and the\n discussions.",
                    link: "Delete Bookclub",
                    spacing: 22,
                    onTap: () {
                      showDeleteBookclubPopup(context);
                    },
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Bookclub Settings",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/check.svg',
            onIconPressed: changesDetected ? _saveChanges : null,
            iconOpacity: changesDetected ? 1.0 : 0.0,
          ),
        ],
      ),
    );
  }
}

class CreateBookPollPage extends StatefulWidget{
  const CreateBookPollPage({
    super.key,
  });

  @override
  State<CreateBookPollPage> createState() => _CreateBookPollState();
  
}

class _CreateBookPollState extends State<CreateBookPollPage>{
  int bookPollCount = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 40,),
                  SizedBox(
                    width: double.infinity,
                    // child: Text("Book Poll"),
                  ),

                  //books 
                  Padding(
                    padding: EdgeInsetsGeometry.only(
                      top: 20,
                      left: 30, 
                      right: 30
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (int i = 0; i <= bookPollCount; i++)...[
                          BookCardHorizontal(crossBtn: (){
                            setState(() {
                              bookPollCount--;
                            });
                          }),
                          SizedBox(height: 20,),
                        ],
                        
                        GestureDetector(
                          onTap: (){
                            setState(() {
                              bookPollCount++;
                            });
                          },
                          child: PlusCircle(size: 30),
                        ),
                        
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Book Poll",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/plus_sign.svg',
            onIconPressed: (){
              setState(() {
                bookPollCount++;
              });
            },
          ),
        ],
      ),
    );
  }
}

class ManageMembersPage extends StatefulWidget{
  const ManageMembersPage({
    super.key,
  });

  @override
  State<ManageMembersPage> createState() => _ManageMembersState();
}

class _ManageMembersState extends State<ManageMembersPage>{
  int members = 20;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [

          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 40,),
                  SizedBox(
                    width: double.infinity,
                    // child: Text("Book Poll"),
                  ),

                  //books 
                  Padding(
                    padding: EdgeInsetsGeometry.only(
                      top: 20,
                      left: 30, 
                      right: 30
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        MemberManageCard(
                          username: "Mehad", 
                          avatarImage: "assets/pfp.png", 
                          actions: true, 
                          joinedOn: "1 Oct",
                          badge: true,
                        ),
                        const SizedBox(height: 10),
                        Divider(
                            color: Colors.black.withOpacity(0.05),
                        ),

                        // members card
                        for (int i = 0; i <= members; i++)...[
                          const SizedBox(height: 10),
                          MemberManageCard(
                            username: "Mehad", 
                            avatarImage: "assets/pfp.png", 
                            actions: false, 
                            joinedOn: "1 Oct",
                            badge: false,
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            color: Colors.black.withOpacity(0.05),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // HEADER
          GoBackHeaderTab(
            pageName: "Manage Members",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            // icon: 'assets/svgs/plus_sign.svg',
            // onIconPressed: (){
            //   setState(() {
            //     bookPollCount++;
            //   });
            // },
          ),
        ],
      ),
    );
  }
}

class MemberManageCard extends StatelessWidget{
  final String username;
  final String avatarImage;
  final String? joinedOn;
  final bool actions;
  final bool? badge;

  const MemberManageCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.actions,
    this.joinedOn,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Member info
        // Padding(padding: EdgeInsetsGeometry.only(
        //   right: 10,
        //   left: 10,
        //   ),
        //   child: 
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundImage: AssetImage(avatarImage),
              ),

              const SizedBox(width: 7),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        username,
                        style: GoogleFonts.breeSerif(
                          fontSize: 12,
                        ),
                      ),

                      if (badge == true)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: SvgPicture.asset(
                            'assets/svgs/badge.svg',
                            width: 10,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 0,),
                  joinedOn != null
                  ? Text("Joined $joinedOn",
                    style: GoogleFonts.figtree(
                      color: Colors.black.withOpacity(0.5),
                      fontSize: 12,
                    )
                  )
                  : SizedBox()
                  ,
                ],
              ),
            ],
          ),
        // ),

        // Members Actions
        actions
        ? Row(
            children: [
              GestureDetector(
                onTap: (){},
                child: Text("Make Admin",
                style: GoogleFonts.figtree(
                  color: Color(0xFFE74265),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                ),
              ),
              SizedBox(width: 10,),
              GestureDetector(
                onTap: (){},
                child: Text("Remove",
                style: GoogleFonts.figtree(
                  color: Color(0xFFE74265),
                  fontWeight: FontWeight.normal,
                  fontSize: 14,
                ),
                ),
              )
            ]
          )
          : SizedBox()
          ,
      ],
    );
  }
}
class PendingRequestsPage extends StatefulWidget {
  final String bookclubId;

  const PendingRequestsPage({super.key, required this.bookclubId});

  @override
  State<PendingRequestsPage> createState() => _PendingRequestsState();
}

class _PendingRequestsState extends State<PendingRequestsPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> requests = [];
  String bookclubName = 'bookclub';
  bool isLoading = true;
  String? busyRequestId;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final club = await supabase
          .from('bookclubs')
          .select('name')
          .eq('id', widget.bookclubId)
          .maybeSingle();

      final rows = await supabase.rpc(
        'get_pending_join_requests',
        params: {'p_bookclub_id': widget.bookclubId},
      );

      if (!mounted) return;
      setState(() {
        bookclubName = (club?['name'] as String?) ?? 'bookclub';
        requests = List<Map<String, dynamic>>.from(
          (rows as List).map((r) => Map<String, dynamic>.from(r as Map)),
        );
        isLoading = false;
      });
    } catch (error) {
      debugPrint('PENDING REQUESTS ERROR: $error');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> review(Map<String, dynamic> request, bool approve) async {
    if (busyRequestId != null) return;

    final online = await NetworkGuard.ensureOnline(context);
    if (!online || !mounted) return;

    final requestId = request['request_id'] as String;
    setState(() => busyRequestId = requestId);

    try {
      await supabase.rpc(
        'review_join_request',
        params: {'p_request_id': requestId, 'p_approve': approve},
      );

      // also clear the matching notification so its buttons disappear
      try {
        await supabase
            .from('notifications')
            .update({'is_read': true})
            .eq('join_request_id', requestId)
            .eq('recipient_id', supabase.auth.currentUser!.id);
      } catch (_) {}

      await load();
    } catch (error) {
      debugPrint('REVIEW ERROR: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not answer the request.')),
      );
    } finally {
      if (mounted) setState(() => busyRequestId = null);
    }
  }

  String ago(String iso) {
    final diff = DateTime.now().difference(DateTime.parse(iso).toLocal());
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min';
    if (diff.inHours < 24) return '${diff.inHours} hrs';
    return '${diff.inDays} d';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : requests.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              right: 50, left: 50, top: 250),
                          child: EmptyState(
                            message: "No pending requests",
                            imageURL:
                                'assets/empty_states/No_notification_empty_state.png',
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: load,
                        child: ListView(
                          padding: const EdgeInsets.only(top: 90, bottom: 40),
                          children: [
                            for (final r in requests) ...[
                              PendingRequestCard(
                                username:
                                    (r['username'] as String?) ?? 'Someone',
                                avatarUrl: r['avatar_url'] as String?,
                                bookclubName: bookclubName,
                                time: ago(r['created_at'] as String),
                                busy: busyRequestId == r['request_id'],
                                onApprove: () => review(r, true),
                                onDeny: () => review(r, false),
                              ),
                              const Divider(color: Color(0xFFE6E6E6)),
                            ],
                          ],
                        ),
                      ),
          ),
          GoBackHeaderTab(
            pageName: "Pending Requests",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class PendingRequestCard extends StatelessWidget {
  final String username;
  final String? avatarUrl;
  final String bookclubName;
  final String time;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onDeny;

  const PendingRequestCard({
    super.key,
    required this.username,
    required this.avatarUrl,
    required this.bookclubName,
    required this.time,
    required this.busy,
    required this.onApprove,
    required this.onDeny,
  });

  @override
  Widget build(BuildContext context) {
    final pink =
        GoogleFonts.figtree(fontSize: 14, color: const Color(0xFFE74265));
    final hasAvatar = avatarUrl != null && avatarUrl!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 5, right: 30, left: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundImage: hasAvatar
                ? NetworkImage(avatarUrl!)
                : const AssetImage('assets/pfp.png') as ImageProvider,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(username, style: GoogleFonts.breeSerif(fontSize: 14)),
                    Text(
                      time,
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: const Color(0xFFA2A2A2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'A user by the name of “$username” wants to join your “$bookclubName” group.',
                  style: GoogleFonts.figtree(
                    fontSize: 12,
                    color: const Color(0xFFA2A2A2),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: busy
                      ? [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ]
                      : [
                          GestureDetector(
                            onTap: onApprove,
                            child: Text(
                              'Approve',
                              style: pink.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 20),
                          GestureDetector(
                            onTap: onDeny,
                            child: Text('Deny', style: pink),
                          ),
                        ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Create announcements
// class AnnouncementsPage extends StatefulWidget{
//   const AnnouncementsPage({
//     super.key,
//   });

//   @override
//   State<AnnouncementsPage> createState() => _AnnouncementsState();
// }

// class _AnnouncementsState extends State<AnnouncementsPage>{
//   DateTime _focusedDay = DateTime.now();
//   DateTime? _selectedDay;

//   final Map<DateTime, List<String>> _announcements = {
//     DateTime(2025, 3, 12): ['New book selection!'],
//     DateTime(2025, 3, 15): ['Location change', 'Reminder'],
//     DateTime(2025, 3, 24): ['Meeting this Friday at 7pm'],
//   };

//   List<String> _getAnnouncementsForDay(DateTime day) {
//     // Normalizes time to midnight so the map key lookup works
//     final key = DateTime(day.year, day.month, day.day);
//     return _announcements[key] ?? [];
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Stack(
//         children: [
//           SafeArea(
//             child: SingleChildScrollView(
//               child:  Padding(
//                 padding: EdgeInsetsGeometry.only(
//                   top: 30,
//                   right: 10,
//                   left: 10
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       SizedBox(height: 30),

//                       TableCalendar(
//                         firstDay: DateTime(2020),
//                         lastDay: DateTime(2030),
//                         focusedDay: _focusedDay,
//                         selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
//                         onDaySelected: (selectedDay, focusedDay) {
//                           setState(() {
//                             _selectedDay = selectedDay;
//                             _focusedDay = focusedDay;
//                           });
//                         },
//                         eventLoader: _getAnnouncementsForDay,
//                         calendarStyle: CalendarStyle(
//                           todayDecoration: BoxDecoration(
//                             color: Colors.black,
//                             shape: BoxShape.circle,
//                           ),
//                           selectedDecoration: BoxDecoration(
//                             color: Color(0xFFE8364A),
//                             shape: BoxShape.circle,
//                           ),
//                           markerDecoration: BoxDecoration(
//                             color: Color(0xFFE8364A),
//                             shape: BoxShape.circle,
//                           ),
//                         ),
//                       ),

//                       Divider(),

//                       Padding(
//                         padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
//                         child: Text(
//                           'Announcements',
//                           style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//                         ),
//                       ),

//                       // No ListView — just map directly to Column children
//                       ..._getAnnouncementsForDay(_selectedDay ?? DateTime.now())
//                           .map((title) => ListTile(title: Text(title)))
//                           .toList(),

//                       if (_getAnnouncementsForDay(_selectedDay ?? DateTime.now()).isEmpty)
//                         Padding(
//                           padding: EdgeInsets.all(20),
//                           child: Text(
//                             'No announcements for this day.',
//                             style: TextStyle(color: Colors.grey),
//                           ),
//                         ),
//                     ],
//                 ),
//               ),
             
//             ),
//           ),

//           GoBackHeaderTab(
//             pageName: "",
//             goBackLabel: "Go Back",
//             onPressed: () => Navigator.pop(context),
//           ),
//         ],
//       ),
//     );
//   }
// }
