import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/buttons/gradient_button.dart';
import 'package:deer_bookclub_app/widgets/buttons/secondary_button.dart';
import 'package:deer_bookclub_app/widgets/Fields/search_bar.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';
import 'package:deer_bookclub_app/widgets/curved_navbar.dart';
import 'package:deer_bookclub_app/widgets/headers/main_header_tab.dart';
import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/cards/book_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>{
  // HOME is active
  int selectedIndex = 0;
  bool isMenuOpen = false;
  
  int bookCount = 0;
  List<String> bookPathsList = [];
  bool isLoadingBooks = true;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final loaded = await _loadLocalBooks(); // List<String>
    setState(() {
      bookPathsList = loaded;
      bookCount = loaded.length;
      isLoadingBooks = false;
    });
  }
  // List<String> localBooks = [];
  // bool isLoadingBooks = true;

  // bool _isUploading = false;
  // double _uploadProgress = 0;
  // String _uploadStatus = '';

  // late final AppLinks _appLinks;
  // StreamSubscription<Uri>? _linkSub;


  // Future<void> _initDeepLinks() async {
  //   _appLinks = AppLinks();
  //   final initialUri = await _appLinks.getInitialLink();
  //   if (initialUri != null) _handleDeepLink(initialUri);
  //   _linkSub = _appLinks.uriLinkStream.listen(_handleDeepLink);
  // }

  // open file picker and saves file path for the epub picked
  Future<String?> _pickEpubFile() async{
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );
    if (result == null || result.files.single.path == null) return null;

    // setState(() {
    //   // bookCount++;
    //   // bookPathsList.add(result.files.single.path);
    // });
    
    return result.files.single.path;
  }

  // get documents
  // create directory deerbooks
  // get the epub title - flowers_in_the_attic.epub
  // create newpath - documents/deerbooks/flowers_in_the_attic.epub
  // copy file from original path(documents/flowers_in_the_attic.epub) to newpath(documents/deerbooks/flowers_in_the_attic.epub)

  // save files locally - create directory and copy the chosen epub file in there
  Future<String?> _saveEpubLocally(String originalPath) async{
    // get documents dir
    final dir = await getApplicationDocumentsDirectory();
    // get the epub name/title - 
    final fileName = originalPath.split('/').last; //flowers_in_the_attic.epub
    // create new path 
    final newPath = '${dir.path}/deerbooks/${fileName}'; //documents/deerbooks/flowers_in_the_attic.epub
    // create directory called deerbooks
    await Directory('${dir.path}/deerbooks').create(recursive: true); //documents/deerbooks/
    // copy the original file to the new path
    final newFile = await File(originalPath).copy(newPath); // copy from og path to documents/deerbooks/flowers_in_the_attic.epub

    // setState(() {
    //   bookPathsList.add(newPath);
    // });
    
    return newFile.path;
  }

  // save the books path to shared preferences
  Future<void> _saveBookPath(String filepath) async{
    final prefs = await SharedPreferences.getInstance();
    // remember where the book path is
    final books = prefs.getStringList('deerbooks') ?? [];
    if (!books.contains(filepath)){
      books.add(filepath);
      await prefs.setStringList('deerbooks', books);
    }
  }

  // Load books from shared preference
  Future<List<String>> _loadLocalBooks() async{
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('deerbooks') ?? [];
  }

  Future<void> addBook() async {
    final pickedPath = await _pickEpubFile();

    if (pickedPath == null) return;

    // final title = pickedPath
    //     .split('/')
    //     .last
    //     .replaceAll('.epub', '');

    // setState(() {
    //   _isUploading = true;
    //   _uploadProgress = 0;
    //   _uploadStatus = 'Saving book…';
    // });
    try {
      final savedPath = await _saveEpubLocally(pickedPath);
      if (savedPath == null) return null;

      await _saveBookPath(savedPath);

      setState(() {
        bookPathsList.add(savedPath);
        bookCount = bookPathsList.length;
      });
    }catch(e){
      print("error $e");
    }
  }

  Future<void> addBook2() async{
    final originalPath = await _pickEpubFile();
    if (originalPath == null ) return null; 
    final localPath = await _saveEpubLocally(originalPath);
    if (localPath == null) return null;
    // add book paths to shared preferences so we can load it everytime you open the app
    await _saveBookPath(localPath);
    setState(() {
      bookPathsList.add(localPath);
      bookCount = bookPathsList.length;
    });
  }

  
  // save file locally
  // Future<String> _saveEpubLocally(String originalPath) async{
  //   // open documents folder
  //   final dir = await getApplicationDocumentsDirectory();
  //   // get the file from originalPath
  //   final fileName = originalPath.split('/').last;
  //   final newPath = '${dir.path}/deerbooks/${fileName}';
  //   // Create a deerbooks folder inside my app's documents directory
  //   await Directory('${dir.path}/deerbooks').create(recursive: true);
  //   // copy file to documents/deerbooks/
  //   final newFile = await File(originalPath).copy(newPath);
  //   return newFile.path;
  // }

  // // save book path using shared preferences so that they dont disappear from the app
  // Future<void> _saveBookPath(String filePath) async{
  //   final prefs = await SharedPreferences.getInstance();
  //   final books = prefs.getStringList('deerbooks') ?? [];
  //   if (!books.contains(filePath)) {
  //     books.add(filePath);
  //     await prefs.setStringList('deerbooks', books);
  //   };
  // }

  // Future<List<String>> _loadLocalBooks() async{
  //   final prefs = await SharedPreferences.getInstance();
  //   return prefs.getStringList('deerbooks') ?? [];
  // }

  // Future<void> addBooks() async{
  //   final pickedPath = await _pickEpubFile();
  //   if (pickedPath == null ) return null;

  //   final title = pickedPath.split('/').last.replaceAll(".epub", "");

  //   setState(() {
  //     _isUploading = true;
  //     _uploadProgress = 0;
  //     _uploadStatus = 'saving status...';
  //   });

  //    try {
  //     final savedPath = await _saveEpubLocally(pickedPath);
  //     await _saveBookPath(savedPath);
  //     setState(() => _uploadStatus = 'Syncing to cloud…');

  //     setState(() => _uploadStatus = 'Done!');
  //     await Future.delayed(const Duration(milliseconds: 500));
  //     setState(() {});
  //   } catch (e) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Book saved locally. Cloud sync failed: $e'),
  //         backgroundColor: Colors.orange.shade700,
  //       ),
  //     );
  //   } finally {
  //     if (mounted) {
  //       setState(() {
  //         _isUploading = false;
  //         _uploadProgress = 0;
  //         _uploadStatus = '';
  //       });
  //     }
  //   }

  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main scrollable content
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    SizedBox(height: 69,),

                    // Search bar
                    CustomSearchBar(
                      placeholder: "Search your Library", 
                      filter: true
                    ),

                    Text("book count: $bookCount"),
                    
                    if (isLoadingBooks)
                      const Center(
                        child: CircularProgressIndicator(),
                      )
                    else if (bookPathsList.isEmpty)
                      const Center(
                        child: Text("No books yet"),
                      )
                    else
                      Column(
                        children: bookPathsList.map((path) {
                          final name = path.split('/').last.replaceAll('.epub', '');

                          return Text(name);
                        }).toList(),
                      ),
                    
                    GradientButton(
                      label: "Upload Ebook",
                      onPressed: addBook,
                    ),

                    // for (final path in _loadLocalBooks())
                    //   Text(path ?? ''),

                    bookCount <= 0 
                    ? HomepageEmptyState()
                    : HomepageBooks(),

                  ],
                ),
              ),
            )
          ),

          // Navbar start
          CurvedNavbar(
            selectedIndex: selectedIndex, 
            onChanged: (index) {
              setState(() {
                selectedIndex = index;
              });
            }
          ),

          // Header
          MainHeaderTab(pageName: "Home",)
        ],
      ),
    );
  }
}

class HomepageEmptyState extends StatelessWidget {
  // final VoidCallback onUploadBook;

  const HomepageEmptyState({
    super.key,
    // required this.onUploadBook,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 75),

        EmptyState(
          message: "You don’t have any\n books yet",
          imageURL: 'assets/empty_states/No_books_empty_crop.png',
        ),

        SizedBox(height: 75),

        GradientButton(
          label: "Upload Ebook",
          onPressed: () {},
          // onPressed: onUploadBook,
        ),

        SizedBox(height: 9),

        SecondaryButton(
          label: "Create Bookclub",
          onPressed: () {},
        ),
      ],
    );
  }
}

class HomepageBooks extends StatefulWidget{
  
  const HomepageBooks({
    super.key,
  });

  @override
  State<HomepageBooks> createState() => _HomepageBooksState();
}

class _HomepageBooksState extends State<HomepageBooks>{
  int showBookclub = 0;
  final ScrollController _bookclubController =  ScrollController();

  // temp books array
  final List<Map<String, String>> books = [
    {
      "title":"One Dark Window",
      "author":"Rachel Gillig",
      "cover":"assets/bookcover.png",
    },
    {
      "title":"You Like It Darker",
      "author":"Stephen King",
      "cover":"assets/bookcover2.png",
    },
    {
      "title":"Rat Queens",
      "author":"Kurtis J. Wiebe",
      "cover":"assets/bookcover3.png",
    },
    {
      "title":"House Of Hollow",
      "author":"Kurtis J. Wiebe",
      "cover":"assets/bookcover4.png",
    },
    {
      "title":"The Likeness",
      "author":"Tana French",
      "cover":"assets/bookcover5.png",
    },
  ];

  final List<Map<String, dynamic>> bookclubs = [
    {
      "bookclub_name":"Deer Bookclub",
      "books": 
      [
        {
          "title":"One Dark Window",
          "author":"Rachel Gillig",
          "cover":"assets/bookcover.png",
        },
        {
          "title":"House of Hollow",
          "author":"Stephen King",
          "cover":"assets/bookcover4.png",
        },
        {
          "title":"The Likeness",
          "author":"Tana French",
          "cover":"assets/bookcover5.png",
        },
      ]
    },
    {
      "bookclub_name":"Second bookclub",
      "books":
      [
        {
          "title":"One Dark Window",
          "author":"Rachel Gillig",
          "cover":"assets/bookcover.png",
        },
        {
          "title":"You Like It Darker",
          "author":"Stephen King",
          "cover":"assets/bookcover2.png",
        },
        {
          "title":"How to sell a haunted house",
          "author":"Grady Hendrix",
          "cover":"assets/bookcover6.png",
        },
      ] 
    },
    {
      "bookclub_name":"Three bookclub",
      "books":
      [
        {
          "title":"You Like It Darker",
          "author":"Stephen King",
          "cover":"assets/bookcover2.png",
        },
        {
          "title":"How to sell a haunted house",
          "author":"Grady Hendrix",
          "cover":"assets/bookcover6.png",
        },
      ] 
    }
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 10,),
          Text("Currently reading",
            style: GoogleFonts.breeSerif(
              color: Colors.black,
              fontSize: 13,
            ) 
          ),
          SizedBox(height: 10,),
          // Our very first slider
          Transform.translate(
            offset: Offset(-24, 0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 250,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.only(right: 24), // ← add this
                itemCount: books.length,
                itemBuilder: (context, index) {
                  final book = books[index];
                  return Padding(
                    padding: EdgeInsetsGeometry.only(
                      left: index == 0 ? 24 : 14,
                    ),
                    child: BookThumbnail(
                      bookTitle: book["title"]!,
                      bookAuthor: book["author"]!,
                      bookCoverURL: book["cover"] as String,
                      progress: 0.6,
                      onClick: () {
                        
                      },
                    ),
                  );
                }
              ),
            ),
          ),

          // Bookclubs
          Transform.translate(
            offset: Offset(-24, 0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: EdgeInsets.only(right: 1),
                itemCount: bookclubs.length,
                controller: _bookclubController,
                itemBuilder: (context, index){

                  final bookclub = bookclubs[index];

                  return Padding(
                    padding: EdgeInsetsGeometry.only(
                      left: index == 0 ? 11 : 0,
                    ),
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          showBookclub = index;
                        });
                        _bookclubController.animateTo(
                          index * 120,
                          duration: Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }, 
                      child: Text(bookclub["bookclub_name"],
                      style: GoogleFonts.breeSerif(
                        fontSize: 20,
                        color: Colors.black,
                      ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          
          // Bookclubs slider
          AnimatedSwitcher(
            duration: Duration(milliseconds: 350),
            transitionBuilder: (child, animation) {

              final slideAnimation = Tween<Offset>(
                begin: Offset(0.05, 0),
                end: Offset.zero,
              ).animate(animation);

              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: slideAnimation,
                  child: child,
                ),
              );
            },
            child: Transform.translate(
              key: ValueKey(showBookclub),
              offset: Offset(-24, 0),
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                height: 270,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: EdgeInsets.only(right: 10),
                  itemCount: (bookclubs[showBookclub]["books"]as List).length,
                  itemBuilder: (context, index){

                    final clubBooks = bookclubs[showBookclub]["books"] as List;
                    final book = clubBooks[index];

                    return Padding(
                      padding: EdgeInsetsGeometry.only(
                        left: index == 0 ? 24 : 14,
                      ),
                      child: BookThumbnail(
                        bookTitle: book["title"]!, 
                        bookAuthor: book["author"]!, 
                        bookCoverURL: book["cover"] as String,
                        progress: 0.47,
                        onClick: () {
                          
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          
          Divider(
            color: Color(0xFFE6E6E6),
          ),
          SizedBox(height: 15,),
          BookCard(
            title: "One Dark Window",
            author: "Rachel Gillig",
            bookCover: 'assets/bookcover.png',
            progress: 0.36,
            clubImage: 'assets/bookclub-pfp.png',
          ),
          BookCard(
            title: "One Dark Window",
            author: "Rachel Gillig",
            bookCover: 'assets/bookcover.png',
            progress: 0.50,
          ),
          SizedBox(height: 160,),
        ],
      )
    );
  }
}