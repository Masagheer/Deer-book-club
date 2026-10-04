// import 'dart:io';
import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
// import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/Fields/custom_input_field.dart';
// import 'package:deer_bookclub_app/widgets/Fields/checkbox.dart';
// import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/buttons/collapsible.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/services/bookclub_book_service.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CurrentBookSettingsPage extends StatefulWidget {
  final String bookclubId;
  final String bookclubBookId;
  final Book currentBook;

  const CurrentBookSettingsPage({
    super.key,
    required this.bookclubId,
    required this.bookclubBookId,
    required this.currentBook,
  });

  @override
  State<CurrentBookSettingsPage> createState() =>
      _CurrentBookSettingsPageState();
}

class _CurrentBookSettingsPageState extends State<CurrentBookSettingsPage> {

  final BookclubBookService _bookclubBookService = BookclubBookService();

  bool changesDetected = false;
  final bookTitleController = TextEditingController();
  String? originalBookTitle;
  
  bool _deletingBook = false;

  @override
  void initState(){
    super.initState();
    loadBookTitle();

    bookTitleController.addListener(_checkForChanges);
  }

  void loadBookTitle(){
    // initially add the name of the book
    final loadedTitle = widget.currentBook.title;
    bookTitleController.text = loadedTitle;
    originalBookTitle = loadedTitle;
  }

  void _checkForChanges(){
    
    final currentBookTitle = bookTitleController.text.trim();

    final newChangesDetected = 
      currentBookTitle != originalBookTitle;

    if (changesDetected != newChangesDetected) {
      setState(() {
        changesDetected = newChangesDetected;
      });
    }

    print(
      'BOOK CHANGES: '
      'name=${currentBookTitle != originalBookTitle}, '
    );

  }

  Future<void> _saveChanges() async {
    final online = await NetworkGuard.ensureOnline(context, message: 'You\'re not connected to the internet.');
    if (!online) {
      return;
    }

    try {
      final newTitle = bookTitleController.text.trim();

      debugPrint('-----------------------------');
      debugPrint('SAVING BOOK: {title: $newTitle}');
      debugPrint('BOOK ID: ${widget.bookclubBookId}');
      debugPrint('-----------------------------');

      final updatedBook = await Supabase.instance.client
          .from('bookclub_books')
          .update({
            'title': newTitle,
          })
          .eq('id', widget.currentBook.id!)
          .select('id, bookclub_id, title')
          .single();

      debugPrint('UPDATED BOOK FROM SUPABASE: $updatedBook');

      if (!mounted) return;

      setState(() {
        originalBookTitle = newTitle;
        changesDetected = false;
      });

      Navigator.pop(context, 'updated');
    } on PostgrestException catch (error) {
      debugPrint('SUPABASE ERROR SAVING BOOK:');
      debugPrint('message: ${error.message}');
      debugPrint('code: ${error.code}');
      debugPrint('details: ${error.details}');
      debugPrint('hint: ${error.hint}');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: ${error.message}'),
        ),
      );
    } catch (error) {
      debugPrint('ERROR SAVING BOOK TITLE: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save book title'),
        ),
      );
    }
  }

  // delete book
  Future<void> _deleteBook() async {
    final online = await NetworkGuard.ensureOnline(context, message: 'You\'re not connected to the internet.');
    if (!online) {
      return;
    }

    if (_deletingBook) return;

    setState(() {
      _deletingBook = true;
    });

    try {
      await _bookclubBookService.deleteBookclubBook(
        bookId: widget.bookclubBookId,
      );

      if (!mounted) return;

      Navigator.pop(context, 'deleted');
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );

      setState(() {
        _deletingBook = false;
      });
    }
  }  
  
  @override
  void dispose(){
    bookTitleController.removeListener(_checkForChanges);
    bookTitleController.dispose();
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
              padding: const EdgeInsets.only(
                top: 60,
                left: 5,
                right: 5,
                bottom: 140,
              ),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // SizedBox(height: 20,),
                  // BookThumbnail(
                  //   bookPath: "",
                  //   bookTitle: "One Dark Window", 
                  //   bookAuthor: "Rachel Gillig", 
                  //   bookCoverURL: 'assets/bookcover.png',
                  //   bookSize: "normal",
                  //   // onEditCover: true,
                  //   onClick: () {
                      
                  //   },
                  // ),
                  Container(
                    width: 150,
                    height: 225,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: widget.currentBook.coverUrl != null ?
                    Image.network(
                      widget.currentBook.coverUrl!,
                      fit: BoxFit.cover,
                    ) :
                    Image.asset(
                      'assets/bookcover.png',
                      fit: BoxFit.cover,
                    ),
                  ),

                  SizedBox(height: 20,),

                  CollapsibleField(
                    title: "Basic Info",
                    type: "Arrow",
                    child: Column(
                      children: [
                        SizedBox(height: 30,),
                        CustomInputField(
                          label: "Book Name",
                          textController: bookTitleController,
                          ),
                        // SizedBox(height: 20,),
                        // CustomTextareaField(
                        //   label: "Description", 
                        //   maxLength: 60,
                        //   height: 100,
                        //   controller: TextEditingController(),
                        // ),
                        SizedBox(height: 30,),
                      ],
                    ),
                  ),

                  // CollapsibleField(
                  //   title: "Required Chapters",
                  //   type: "Arrow",
                  //   child: Column(
                  //     children: [
                  //       SizedBox(height: 30,),
                  //       RequiredChapters(),
                  //       SizedBox(height: 20,),
                  //       // CustomInputField(label: "Start Chapter",),
                  //       // SizedBox(height: 20,),
                  //       // CustomInputField(label: "End Chapter",),
                  //       // SizedBox(height: 30,),
                  //     ],
                  //   ),
                  // ),

                  // CollapsibleField(
                  //   title: "Advanced Settings",
                  //   type: "Arrow",
                  //   child: Column(
                  //     children: [
                  //         CheckBox(
                  //         title: "Mark current book as DNF",
                  //         desc: "If not everyone has finished the book, mark it as finished to start reading the next book",
                  //         ),
                  //       SizedBox(height: 20,),
                  //       CustomTextareaField(
                  //         label: "Add Note(optional)", 
                  //         maxLength: 60,
                  //         height: 100,
                  //         controller: TextEditingController(),
                  //       ),
                  //       SizedBox(height: 40,),
                  //     ],
                  //   ),
                  // ),

                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _deleteBook,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 18,
                          horizontal: 16,
                        ),
                        child: Footer(
                          description: "We’ve decided not to continue this book",
                          link: "DNF/Delete Book",
                          onTap: () {
                            if (!_deletingBook) {
                              _deleteBook();
                            }
                          },
                        )
                      ),
                    ),
                  )

                  // Footer(
                  //   description: "We’ve decided not to continue this book",
                  //   link: "DNF/Delete Book",
                  //   onTap: () {
                  //     if (!_deletingBook) {
                  //       _deleteBook();
                  //     }
                  //   },
                  // )
                ],
              ),
            ),
          ),
          
          // HEADER
          GoBackHeaderTab(
            pageName: "Current Book Settings",
            goBackLabel: "Cancel",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/check.svg',
            onIconPressed: changesDetected ? _saveChanges : null,
            iconOpacity: changesDetected ? 1.0 : 0.0,
            // icon: 'assets/svgs/edit_pen.svg',
            // onIconPressed: () {
            //   Navigator.push(context, 
            //   MaterialPageRoute(builder: (context) => BookclubSettingsPage())
            //   );
            // },
          ),

          if (_deletingBook)
            Positioned.fill(
              child: Container(
                color: Colors.white.withOpacity(0.7),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),

        ],
      ),
    );
  }
}

class RequiredChapters extends StatefulWidget{

  const RequiredChapters({
    super.key,
  });

  @override
  State<RequiredChapters> createState() => RequiredChaptersState();
}

enum ReadingType {
  chapters,
  page,
}

class RequiredChaptersState extends State<RequiredChapters>{
  ReadingType selectedType = ReadingType.chapters;

  bool isChapter(){
    if (selectedType == ReadingType.chapters){
      return true;
    }else{
      return false;
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () {
                setState(() {
                  selectedType = ReadingType.chapters;
                });
              },
              // width: 70,
                child:  SizedBox(
                  // width: 20,
                  // height: 40,
                  child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text("Chapters",
                    style: GoogleFonts.breeSerif(
                      fontSize: 13,
                    ),
                    ),
                    const SizedBox(width: 10),
                    CustomRadio(
                      selected: selectedType == ReadingType.chapters,
                      size: 20,
                      onTap: () {
                        setState(() {
                          selectedType = ReadingType.chapters;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            // const SizedBox(width: 10),
            GestureDetector(
              onTap: () {
                setState(() {
                  selectedType = ReadingType.chapters;
                });
              },
              // width: 70,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text("Page Numbers",
                  style: GoogleFonts.breeSerif(
                    fontSize: 13,
                  ),
                  ),
                  const SizedBox(width: 10),
                  CustomRadio(
                    selected: selectedType == ReadingType.page,
                    size: 20,
                    onTap: () {
                      setState(() {
                        selectedType = ReadingType.page;
                      });
                    },
                  ),
                ],
              ),
            ),
            
          ],
        ),

        SizedBox(height: 20,),

        // chapters
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(isChapter() ? "Chapters" : "Pages",
            style: GoogleFonts.breeSerif(
              fontSize: 12,
            ),
            ),
            Row(
              children: [
                SizedBox(
                  width: 90,
                  child: CustomInputField(
                    label: "Start",
                  ),
                ),
                SizedBox(width: 10,),
                SizedBox(
                  width: 90,
                  child: CustomInputField(
                    label: "End",
                  ),
                ),
              ],
              
            ),
          ],
        ),


      ],
    );
  }
}

class CustomRadio extends StatelessWidget{
  final VoidCallback onTap;
  final bool selected; 
  final double? size;

  const CustomRadio({
    super.key,
    required this.onTap,
    required this.selected,
    this.size,
  });

  double radioSize(){
    if (size != null){
      return size!;
    }else{
      return 25.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: radioSize(),
        height: radioSize(),

        child: Stack(
          alignment: Alignment.center,
          children: [
            // bottom pink circle
            Container(
              width: radioSize(),
              height: radioSize(),

              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE74265),
              ),
            ),

            // white animated top circle
            AnimatedScale(
              scale: selected ? 0.7 : 1, 
              duration: Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Container(
                width: radioSize() - 2.0,
                height: radioSize() - 2.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}