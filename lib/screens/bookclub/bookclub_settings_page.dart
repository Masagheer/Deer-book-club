import 'dart:io';
import 'dart:async';
import 'package:deer_bookclub_app/services/format_date.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_new_bookclub.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart';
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
import 'package:deer_bookclub_app/services/open_profile.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'delete_bookclub_flow.dart';
import 'package:deer_bookclub_app/services/join_request_service.dart';
import 'package:deer_bookclub_app/widgets/cards/join_request_card.dart';
import 'package:deer_bookclub_app/screens/public_profile_page.dart';
import 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart';
// import 'package:deer_bookclub_app/widgets/social/social_links_editor.dart';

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

  bool isSaving = false;
  bool rulesMissing = false; // rules are on but there's no real rule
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

  // social media links
  // List<String> socialLinks = [];
  // List<String> originalSocialLinks = [];
  // bool socialInvalid = false;

  String? nameError;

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

  String? _validateName(String value) {
    final t = value.trim();
    if (t.isEmpty) return 'Bookclub name must not be empty';
    if (t.length > 40) return 'Bookclub name must be 40 characters or less';
    return null;
  }

  void _checkForChanges() {
    // nothing loaded yet, so there is nothing to compare against
    if (isLoadingBookclub || originalName == null) return;

    final currentName = nameController.text.trim();
    final currentBio = bioController.text.trim();
    final error = _validateName(currentName);

    final currentRules = rules
        .map((r) => r.trim())
        .where((r) => r.isNotEmpty)
        .toList();

    final rulesChanged = !listEquals(currentRules, originalRules);

    // only care about rule problems while rules are switched on
    final missing = rulesEnabled == true && currentRules.isEmpty;
    final hasRuleValidationError =
        rulesEnabled == true && ruleValidation.contains(false);

    final newChangesDetected =
        currentName != originalName ||
        currentBio != originalBio ||
        rulesChanged ||
        rulesEnabled != originalRulesEnabled ||
        selectedBookclubImage != null;

    final finalChangesDetected =
        newChangesDetected && !hasRuleValidationError && !missing && error == null;

    if (changesDetected != finalChangesDetected ||
        nameError != error ||
        rulesMissing != missing) {
      setState(() {
        changesDetected = finalChangesDetected;
        nameError = error;
        rulesMissing = missing;
      });
    }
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

      originalName = loadedName;
      originalBio = loadedBio;
      originalImageUrl = _cacheBust(loadedImageUrl);
      originalRulesEnabled = loadedRulesEnabled;

      originalRules = List<String>.from(loadedRules);
      rules = List<String>.from(loadedRules);

      ruleControllers = rules
          .map((rule) => TextEditingController(text: rule))
          .toList();

      ruleValidation = List.generate(rules.length, (_) => true);

      selectedBookclubImage = null;

      // prefill the fields; the checkmark stays hidden until something changes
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
        setState(() => isLoadingBookclub = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load the bookclub.')),
        );
      }
    }
  }

  Future<void> _deleteOldBookclubImage(String? oldUrl) async {
    if (oldUrl == null || oldUrl.isEmpty) return;

    const marker = '/object/public/bookclub-images/';
    final index = oldUrl.indexOf(marker);
    if (index == -1) return;

    final oldPath = Uri.decodeComponent(
      oldUrl.substring(index + marker.length).split('?').first,
    );

    try {
      final removed = await Supabase.instance.client.storage
          .from('bookclub-images')
          .remove([oldPath]);
      debugPrint('OLD BOOKCLUB IMAGE REMOVED: ${removed.length}');
    } catch (e) {
      debugPrint('OLD BOOKCLUB IMAGE DELETE ERROR: $e');
    }
  }

  Future<void> _evictFromImageCache(
    String? oldUrl,
    String? oldDisplayedUrl,
  ) async {
    // Old network image (raw url + the ?v=... one the page displays)
    for (final url in {oldUrl, oldDisplayedUrl}) {
      if (url != null && url.isNotEmpty) {
        await NetworkImage(url).evict();
      }
    }

    // Local copy: it's overwritten at the same file path, so Flutter would
    // keep showing the old decoded image until it's evicted
    final localPath =
        await _localStorage.getBookclubImagePath(widget.bookclubId);
    if (localPath != null) {
      await FileImage(File(localPath)).evict();
    }
  }

  Future<void> _saveChanges() async {
    if (isSaving) return;
    setState(() => isSaving = true);

    try {
      final online = await NetworkGuard.ensureOnline(
        context,
        message: 'You\'re not connected to the internet.',
      );
      if (!online) return;
      if (_validateName(nameController.text) != null) return;

      // Remember the OLD image before anything overwrites these
      final oldImageUrl = bookclubImageUrl;      // raw url from the database
      final oldDisplayedUrl = originalImageUrl;  // same image with ?v=...

      final cleanRules = rules.map((r) => r.trim()).where((r) => r.isNotEmpty).toList();
      if (rulesEnabled == true && cleanRules.isEmpty) return; // safety net

      final updates = {
        'name': nameController.text.trim(),
        'bio': bioController.text.trim(),
        'rules_enabled': rulesEnabled,
        'rules': cleanRules,
        // 'social_links': socialLinks,
      };

      String? imageUrl;

      if (selectedBookclubImage != null) {
        // Same path every time, so a save overwrites instead of piling up files
        final filePath = '${widget.bookclubId}/cover.jpg';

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

        final baseUrl = Supabase.instance.client.storage
            .from('bookclub-images')
            .getPublicUrl(filePath);

        // The path never changes, so the URL must, or other devices/CDN show the old image
        imageUrl = '$baseUrl?v=${DateTime.now().millisecondsSinceEpoch}';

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
        // 'rules': rules,
        'rules': cleanRules,
        'member_count': 0,
        'can_edit': true,
        // 'social_links': socialLinks,
      };

      await _localStorage.saveBookclub(widget.bookclubId, savedBookclub);

      if (selectedBookclubImage != null) {
        await _localStorage.saveBookclubImage(
          widget.bookclubId,
          selectedBookclubImage!,
        );

        // No deleting from Storage anymore, the file was overwritten.
        // Just clear the old image from Flutter's cache.
        await _evictFromImageCache(oldImageUrl, oldDisplayedUrl);
      }

      if (!mounted) return;

      setState(() {
        originalName = nameController.text.trim();
        originalBio = bioController.text.trim();
        if (imageUrl != null) {
          bookclubImageUrl = imageUrl;
          originalImageUrl = imageUrl; // already has ?v=, no need to bust again
        }
        originalRulesEnabled = rulesEnabled;
        selectedBookclubImage = null;
        changesDetected = false;
        originalRules = cleanRules;
        // originalSocialLinks = List<String>.from(socialLinks);
      });

      Navigator.pop(context, 'updated');
    } on StorageException catch (error) {
      debugPrint('Failed to upload bookclub image: ${error.message}');
    } on PostgrestException catch (error) {
      debugPrint('Failed to save bookclub: ${error.message}');
    } catch (error) {
      debugPrint('ERROR SAVING BOOKCLUB: $error');
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  // Future<void> deleteBookclub(String bookclubId) async {
  //   final online = await NetworkGuard.ensureOnline(context, message: 'You\'re not connected to the internet.');
  //   if (!online) {
  //     return;
  //   }

  //   final response = await Supabase.instance.client.functions.invoke(
  //     'delete-bookclub',
  //     body: {
  //       'bookclubId': bookclubId,
  //     },
  //   );

  //   if (response.status != 200) {
  //     throw Exception(
  //       response.data?['error'] ?? 'Failed to delete bookclub',
  //     );
  //   }

  //   await _localStorage.deleteBookclub(bookclubId);

  //   if (!mounted) return;
  // }

  String _cacheBust(String? url) {
    if (url == null || url.isEmpty) return url ?? '';

    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}v=${DateTime.now().millisecondsSinceEpoch}';
  }

  // ================================================================
  // DELETE BOOKCLUB POPUP
  // ================================================================

  // void showDeleteBookclubPopup(BuildContext context) {
    
  //   showModalBottomSheet(
  //     context: context,
  //     backgroundColor: Colors.transparent,
  //     isScrollControlled: true,
  //     builder: (context) {
  //       return BookclubLeavePopup(
  //         imageUrl: bookclubImageUrl,
  //         question:
  //             "Are you sure you wanna delete this bookclub?",
  //         firstButtonText: "Delete Bookclub",
  //         secondButtonText: "Cancel",
  //         firstButtonOnPressed: () async {
  //           try{
  //             await deleteBookclub(widget.bookclubId);
  //             Navigator.push(context, MaterialPageRoute(builder: ((context) => BookclubPage())));
  //           } catch (error){
  //             debugPrint('failed to delete bookclub because of ${error}');
  //           }
  //         },
  //         secondButtonOnPressed: () {
  //           Navigator.pop(context);
  //         },
  //       );
  //     },
  //   );
  // }

  Future<void> _showInviteSheet() async {
    final invited = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _InviteSheet(bookclubId: widget.bookclubId),
    );

    if (invited != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invitation sent to @$invited.')),
      );
    }
  }

  // Future<void> _showInviteSheet() async {
  //   final emailController = TextEditingController();
  //   bool sending = false;

  //   await showModalBottomSheet(
  //     context: context,
  //     backgroundColor: Colors.transparent,
  //     isScrollControlled: true,
  //     builder: (sheetContext) => StatefulBuilder(
  //       builder: (context, setSheet) => Padding(
  //         padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
  //         child: Container(
  //           decoration: const BoxDecoration(
  //             color: Colors.white,
  //             borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  //           ),
  //           padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
  //           child: Column(
  //             mainAxisSize: MainAxisSize.min,
  //             children: [
  //               Text('Invite members', style: GoogleFonts.breeSerif(fontSize: 24)),
  //               const SizedBox(height: 20),
  //               CustomInputField(label: "Email address", textController: emailController),
  //               const SizedBox(height: 16),
  //               GestureDetector(
  //                 onTap: sending ? null : () async {
  //                   final email = emailController.text.trim();
  //                   if (!email.contains('@')) return;
  //                   setSheet(() => sending = true);
  //                   try {
  //                     await Supabase.instance.client.rpc('invite_to_bookclub',
  //                         params: {'p_bookclub_id': widget.bookclubId, 'p_email': email});
  //                     if (!sheetContext.mounted) return;
  //                     Navigator.pop(sheetContext);
  //                     ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(
  //                       content: Text('If that email has an account, they were invited.'),
  //                     ));
  //                   } catch (e) {
  //                     debugPrint('INVITE ERROR: $e');
  //                     setSheet(() => sending = false);
  //                     ScaffoldMessenger.of(this.context).showSnackBar(
  //                       const SnackBar(content: Text('Could not send the invitation.')),
  //                     );
  //                   }
  //                 },
  //                 child: Container(
  //                   width: double.infinity, height: 54, alignment: Alignment.center,
  //                   decoration: BoxDecoration(
  //                     borderRadius: BorderRadius.circular(14),
  //                     gradient: const LinearGradient(
  //                       colors: [Color(0xFFE74265), Color(0xFFEE8095)]),
  //                   ),
  //                   child: Text(sending ? 'Sending...' : 'Send invitation',
  //                       style: GoogleFonts.figtree(
  //                           color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
  //                 ),
  //               ),
  //               const SizedBox(height: 8),
  //               TextButton(
  //                 onPressed: () => Share.share(
  //                   'Check out this bookclub on Deer Bookclub: https://deerbookclub.com/bookclub/${widget.bookclubId}?v=2',
  //                 ),
  //                 child: Text('Share bookclub',
  //                     style: GoogleFonts.figtree(
  //                         color: const Color(0xFFE74265), fontSize: 16)),
  //               ),
  //             ],
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  //   // emailController.dispose();
  // }

  // Future<void> _showInviteSheet() async {
  //   await showModalBottomSheet(
  //     context: context,
  //     backgroundColor: Colors.transparent,
  //     isScrollControlled: true,
  //     builder: (_) => _InviteSheet(bookclubId: widget.bookclubId),
  //   );
  // }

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
                      setState(() => selectedBookclubImage = image);
                      _checkForChanges();
                    },
                    // onImageSelected: (image) {
                    //   setState(() {
                    //     selectedBookclubImage = image;
                    //     changesDetected = true;
                    //   });
                    // },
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
                          enableError: nameError != null,
                          errorMessage: nameError,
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
                      setState(() {
                        rulesEnabled = value;
                        if (value && rules.isEmpty) {
                          rules.add('');
                          ruleControllers.add(TextEditingController());
                          ruleValidation.add(true);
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
                  // CollapsibleField(
                  //   title: "Social Links",
                  //   type: "Arrow",
                  //   child: Padding(
                  //     padding: const EdgeInsets.only(top: 10, bottom: 10),
                  //     child: isLoadingBookclub
                  //         ? const SizedBox.shrink()
                  //         : SocialLinksEditor(
                  //             initialLinks: socialLinks, // always the current list, so collapsing never loses edits
                  //             onChanged: (links, invalid) {
                  //               socialLinks = links;
                  //               socialInvalid = invalid;
                  //               _checkForChanges();
                  //             },
                  //           ),
                  //   ),
                  // ),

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
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ManageMembersPage(
                            bookclubId: widget.bookclubId,
                          ),
                        ),
                      );
                    },
                  ),
                  SettingsListItem(
                    title: "Invite Members",
                    onPressed: () => _showInviteSheet(),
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
                          title: "Mark current book as DNF for yourself",
                          desc: "Mark it as DNF and will not be counted towards the bookclub’s reading history.",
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
                      showDeleteBookclubFlow(
                        context: context,
                        bookclubId: widget.bookclubId,   // use whatever your settings page calls it
                        imageUrl: bookclubImageUrl!,              // the club image string it already has
                      );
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
            onIconPressed: (changesDetected && !isSaving) ? _saveChanges : null,
            iconOpacity: (changesDetected && !isSaving) ? 1.0 : 0.0,
            isLoading: isSaving,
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

class ManageMembersPage extends StatefulWidget {
  final String bookclubId;

  const ManageMembersPage({
    super.key,
    required this.bookclubId,
  });

  @override
  State<ManageMembersPage> createState() => _ManageMembersState();
}

class _ManageMembersState extends State<ManageMembersPage> {
  List<Map<String, dynamic>> members = [];
  bool isLoading = true;
  String? myRole;
  String? myId;

  @override
  void initState() {
    super.initState();
    loadMembers();
  }

  Future<void> loadMembers() async {
    try {
      final memberResponse = await Supabase.instance.client
          .from('bookclub_members')
          .select('user_id, role, joined_at') // <-- joined_at, not created_at
          .eq('bookclub_id', widget.bookclubId)
          .eq('status', 'active')
          .order('joined_at', ascending: true);

      final memberRows = List<Map<String, dynamic>>.from(memberResponse);

      if (memberRows.isEmpty) {
        if (!mounted) return;
        setState(() {
          members = [];
          isLoading = false;
        });
        return;
      }

      final userIds =
          memberRows.map((member) => member['user_id'] as String).toList();

      final profileResponse = await Supabase.instance.client
          .from('profiles')
          .select('id, username, avatar_url')
          .inFilter('id', userIds);

      final profileRows = List<Map<String, dynamic>>.from(profileResponse);

      final profilesById = {
        for (final profile in profileRows) profile['id']: profile,
      };

      final combinedMembers = memberRows.map((member) {
        final profile = profilesById[member['user_id']];
        return {
          ...member,
          'username': profile?['username'],
          'avatar_url': profile?['avatar_url'],
        };
      }).toList();

      // Owner first, then admins, then members (each group by join date)
      int rank(String role) => role == 'owner' ? 0 : (role == 'admin' ? 1 : 2);
      combinedMembers.sort((a, b) {
        final r = rank(a['role']).compareTo(rank(b['role']));
        if (r != 0) return r;
        return (a['joined_at'] as String).compareTo(b['joined_at'] as String);
      });

      debugPrint('MEMBERS LOADED: $combinedMembers');

      if (!mounted) return;
      setState(() {
        members = combinedMembers;
        isLoading = false;
      });

      final uid = Supabase.instance.client.auth.currentUser?.id;
      final mine = combinedMembers.where((m) => m['user_id'] == uid).toList();

      setState(() {
        members = combinedMembers;
        myId = uid;
        myRole = mine.isEmpty ? null : mine.first['role'] as String?;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('ERROR LOADING MEMBERS: $e');
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> changeRole(String userId, String newRole) async {
    try {
      await Supabase.instance.client.rpc('set_member_role', params: {
        'p_bookclub_id': widget.bookclubId,
        'p_user_id': userId,
        'p_role': newRole,
      });
      await loadMembers();
    } on PostgrestException catch (e) {
      debugPrint('ERROR CHANGING ROLE: ${e.message}');
      _showError(e.message);
    } catch (e) {
      debugPrint('ERROR CHANGING ROLE: $e');
      _showError('Could not change role.');
    }
  }

  // Future<void> changeRole(String userId, String newRole) async {
  //   try {
  //     // .select() returns the updated rows so we can detect silent RLS blocks
  //     final updated = await Supabase.instance.client
  //         .from('bookclub_members')
  //         .update({'role': newRole})
  //         .eq('bookclub_id', widget.bookclubId)
  //         .eq('user_id', userId)
  //         .eq('status', 'active')
  //         .select();

  //     if (updated.isEmpty) {
  //       _showError('Could not change role (no permission?).');
  //       return;
  //     }

  //     await loadMembers();
  //   } catch (e) {
  //     debugPrint('ERROR CHANGING MEMBER ROLE: $e');
  //     _showError('Could not change role.');
  //   }
  // }

  Future<void> removeMember(String userId) async {
    try {
      await Supabase.instance.client.rpc(
        'remove_bookclub_member',
        params: {'p_bookclub_id': widget.bookclubId, 'p_user_id': userId},
      );
      await loadMembers();
    } on PostgrestException catch (e) {
      debugPrint('ERROR REMOVING MEMBER: ${e.message} | ${e.details} | ${e.hint}');
      _showError(e.message);
    } catch (e) {
      debugPrint('ERROR REMOVING MEMBER: $e');
      _showError('Could not remove member.');
    }
  }

  Future<void> _confirmRemove(String userId, String username) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      // tapping outside or dragging down closes it and returns null
      isDismissible: true,
      enableDrag: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // drag handle
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 28),

                  Text(
                    'Remove member?',
                    style: GoogleFonts.breeSerif(fontSize: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Are you sure you want to remove $username from this bookclub?',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: 16,
                      color: const Color(0xFFA2A2A2),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Remove (gradient, same look as your other buttons)
                  GestureDetector(
                    onTap: () => Navigator.pop(sheetContext, true),
                    child: Container(
                      width: double.infinity,
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE74265), Color(0xFFF7D7DE)],
                          stops: [0.45, 1.0],
                        ),
                      ),
                      child: Text(
                        'Remove member',
                        style: GoogleFonts.figtree(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Cancel
                  TextButton(
                    onPressed: () => Navigator.pop(sheetContext, false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.figtree(
                        color: Colors.black54,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    // true only when "Remove member" was tapped; outside tap gives null
    if (confirmed == true) {
      await removeMember(userId);
    }
  }

  // Future<void> _confirmRemove(String userId, String username) async {
  //   final confirmed = await showDialog<bool>(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       backgroundColor: Colors.white,
  //       title: Text('Remove member?', style: GoogleFonts.breeSerif()),
  //       content: Text(
  //         'Are you sure you want to remove $username from this bookclub?',
  //         style: GoogleFonts.figtree(),
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context, false),
  //           child: Text('Cancel',
  //               style: GoogleFonts.figtree(color: Colors.black54)),
  //         ),
  //         TextButton(
  //           onPressed: () => Navigator.pop(context, true),
  //           child: Text('Remove',
  //               style: GoogleFonts.figtree(
  //                 color: const Color(0xFFE74265),
  //                 fontWeight: FontWeight.bold,
  //               )),
  //         ),
  //       ],
  //     ),
  //   );

  //   if (confirmed == true) {
  //     await removeMember(userId);
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        const SizedBox(height: 40),
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 20,
                            left: 30,
                            right: 30,
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < members.length; i++) ...[
                                MemberManageCard(
                                  username:
                                      members[i]['username'] ?? 'Unknown User',
                                  avatarImage: members[i]['avatar_url'],
                                  joinedOn: formatDate(members[i]['joined_at']),
                                  role: members[i]['role'],
                                  onMakeAdmin: () => changeRole(
                                    members[i]['user_id'],
                                    'admin',
                                  ),
                                  onDemoteAdmin: () => changeRole(
                                    members[i]['user_id'],
                                    'member',
                                  ),
                                  onRemove: () => _confirmRemove(
                                    members[i]['user_id'],
                                    members[i]['username'] ?? 'this user',
                                  ),
                                  canChangeRole: myRole == 'owner' && members[i]['role'] != 'owner',
                                  canRemove: members[i]['user_id'] != myId &&
                                      ((myRole == 'owner' && members[i]['role'] != 'owner') ||
                                      (myRole == 'admin' && members[i]['role'] == 'member')),
                                  onProfileTap: () => openProfile(context, members[i]['user_id'] as String?),
                                ),
                                if (i != members.length - 1) ...[
                                  const SizedBox(height: 10),
                                  Divider(
                                    color: Colors.black.withOpacity(0.05),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          GoBackHeaderTab(
            pageName: "Manage Members",
            goBackLabel: "Go Back",
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class MemberManageCard extends StatelessWidget {
  final String username;
  final String? avatarImage;
  final String? joinedOn;
  final String role;

  final VoidCallback onMakeAdmin;
  final VoidCallback onDemoteAdmin;
  final VoidCallback onRemove;
  final bool canChangeRole;
  final bool canRemove;
  final VoidCallback? onProfileTap;
  // constructor: required this.canChangeRole, required this.canRemove,

  const MemberManageCard({
    super.key,
    required this.username,
    required this.avatarImage,
    required this.joinedOn,
    required this.role,
    required this.onMakeAdmin,
    required this.onDemoteAdmin,
    required this.onRemove,
    required this.canChangeRole,
    required this.canRemove,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isOwner = role == 'owner';
    final bool isAdmin = role == 'admin';
    final bool hasAvatar = avatarImage != null && avatarImage!.isNotEmpty;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Member info
        Expanded(
          child: Row(
            children: [
              GestureDetector(
                onTap: onProfileTap,
                child: 
                CircleAvatar(
                  radius: 15,
                  backgroundImage: avatarProvider(avatarImage),
                )
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            username,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.breeSerif(fontSize: 12),
                          ),
                        ),
                        // Owner badge
                        if (isOwner)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: SvgPicture.asset(
                              'assets/svgs/badge.svg',
                              width: 10,
                            ),
                          ),
                      ],
                    ),
                    if (joinedOn != null)
                      Text(
                        "Joined $joinedOn",
                        style: GoogleFonts.figtree(
                          color: Colors.black.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Actions (hidden for the owner)
        if (canChangeRole || canRemove)
          Row(
            children: [
              if (canChangeRole)
                GestureDetector(
                  onTap: isAdmin ? onDemoteAdmin : onMakeAdmin,
                  child: Text(
                    isAdmin ? "Demote Admin" : "Make Admin",
                    style: GoogleFonts.figtree(
                      color: const Color(0xFFE74265),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              if (canChangeRole && canRemove) const SizedBox(width: 12),
              if (canRemove)
                GestureDetector(
                  onTap: onRemove,
                  child: const Icon(Icons.delete_outline,
                      color: Color(0xFFE74265), size: 20),
                ),
            ],
          ),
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

      final rows = await JoinRequestService.pending(widget.bookclubId);

      if (!mounted) return;
      setState(() {
        bookclubName = (club?['name'] as String?) ?? 'bookclub';
        requests = rows;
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
      await JoinRequestService.review(requestId, approve);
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
                              JoinRequestCard(
                                username: (r['username'] as String?) ?? 'Someone',
                                avatarUrl: r['avatar_url'] as String?,
                                bookclubName: bookclubName,
                                time: ago(r['created_at'] as String),
                                busy: busyRequestId == r['request_id'],
                                onApprove: () => review(r, true),
                                onDeny: () => review(r, false),
                                onProfileTap: r['requester_id'] == null
                                    ? null
                                    : () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                PublicProfilePage(userId: r['requester_id'] as String),
                                          ),
                                        ),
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
            backgroundImage: avatarProvider(avatarUrl),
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

enum _UserCheck { idle, checking, found, notFound }

class _InviteSheet extends StatefulWidget {
  final String bookclubId;
  const _InviteSheet({required this.bookclubId});

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  static final _usernameRe = RegExp(r'^[A-Za-z0-9_.]+$');
  static const _green = Color(0xFF2E9E6B);

  final _controller = TextEditingController();
  Timer? _debounce;
  int _checkId = 0; // invalidates stale lookups
  String _last = '';
  _UserCheck _check = _UserCheck.idle;
  String? _error;
  bool _sending = false;

  String get _username =>
      _controller.text.trim().replaceFirst(RegExp(r'^@'), '');

  bool get _canSend {
    final u = _username;
    return !_sending &&
        u.length >= 3 &&
        u.length <= 20 &&
        _usernameRe.hasMatch(u) &&
        _check != _UserCheck.checking &&
        _check != _UserCheck.notFound;
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged() {
    final u = _username;
    if (u == _last) return; // selection changes also fire this listener
    _last = u;

    _debounce?.cancel();
    _checkId++;

    String? shapeError;
    if (u.length > 20) {
      shapeError = 'Username must be 20 characters or less';
    } else if (u.isNotEmpty && !_usernameRe.hasMatch(u)) {
      shapeError = 'Use only letters, numbers, "." and "_"';
    }

    final lookup = u.length >= 3 && shapeError == null;
    setState(() {
      _error = shapeError;
      _check = lookup ? _UserCheck.checking : _UserCheck.idle;
    });

    if (!lookup) return;
    _debounce = Timer(const Duration(milliseconds: 500), () => _lookup(u));
  }

  /// Same availability check the register page uses:
  /// "available" means nobody has that username, so the user doesn't exist.
  Future<void> _lookup(String u) async {
    final id = ++_checkId;
    try {
      final available = await Supabase.instance.client
          .rpc('is_username_available', params: {'p_username': u});
      if (!mounted || id != _checkId) return;
      final missing = available == true;
      setState(() {
        _check = missing ? _UserCheck.notFound : _UserCheck.found;
        _error = missing ? 'No user with that username' : null;
      });
    } catch (_) {
      if (!mounted || id != _checkId) return;
      // can't tell (offline?): the server checks again when sending
      setState(() => _check = _UserCheck.idle);
    }
  }

  Future<void> _send() async {
    if (!_canSend) return;
    final u = _username;
    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      final res = await Supabase.instance.client.rpc(
        'invite_to_bookclub_by_username',
        params: {'p_bookclub_id': widget.bookclubId, 'p_username': u},
      );
      if (!mounted) return;

      final result = (res as String?) ?? '';
      if (result == 'invited') {
        Navigator.pop(context, u);
        return;
      }

      final messages = {
        'not_found': 'No user with that username',
        'already_member': '@$u is already in this bookclub.',
        'already_invited': '@$u already has a pending invitation.',
        'self': 'You can\'t invite yourself.',
      };
      setState(() {
        _sending = false;
        _error = messages[result] ?? 'Could not send the invitation.';
        if (result == 'not_found') _check = _UserCheck.notFound;
      });
    } catch (e) {
      debugPrint('INVITE ERROR: $e');
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'Could not send the invitation.';
      });
    }
  }

  Widget _status() {
    if (_check == _UserCheck.checking) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 13,
            height: 13,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFFE74265)),
          ),
          const SizedBox(width: 8),
          Text('Checking...',
              style: GoogleFonts.figtree(
                  fontSize: 12.5, color: const Color(0xFFA2A2A2))),
        ],
      );
    }
    if (_check == _UserCheck.found && _error == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 16, color: _green),
          const SizedBox(width: 6),
          Text('@$_username found. They\'ll get a notification.',
              style: GoogleFonts.figtree(fontSize: 12.5, color: _green)),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Invite members', style: GoogleFonts.breeSerif(fontSize: 24)),
              const SizedBox(height: 6),
              Text(
                'Invite someone by their username. They\'ll get a notification where they can accept or decline.',
                textAlign: TextAlign.center,
                style: GoogleFonts.figtree(
                    fontSize: 14, color: const Color(0xFFA2A2A2)),
              ),
              const SizedBox(height: 20),
              CustomInputField(
                label: "Username",
                textController: _controller,
                enableError: _error != null,
                errorMessage: _error,
              ),
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: _status()),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: _canSend ? _send : null,
                child: Opacity(
                  opacity: _canSend ? 1 : 0.5,
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                          colors: [Color(0xFFE74265), Color(0xFFEE8095)]),
                    ),
                    child: Text(
                      _sending ? 'Sending...' : 'Send invitation',
                      style: GoogleFonts.figtree(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Share.share(
                  'Check out this bookclub on Deer Bookclub: https://deerbookclub.com/bookclub/${widget.bookclubId}?v=2',
                ),
                child: Text('Share bookclub',
                    style: GoogleFonts.figtree(
                        color: const Color(0xFFE74265), fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}