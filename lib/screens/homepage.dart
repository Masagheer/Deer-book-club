import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:epubx/epubx.dart' as epubx;
import 'package:xml/xml.dart';
import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/models/book.dart';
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
  List<Book> books = [];

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  // open file picker and saves file path for the epub picked
  Future<String?> _pickEpubFile() async{
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['epub'],
    );
    if (result == null || result.files.single.path == null) return null;
    return result.files.single.path;
  }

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

  // Future<void> _loadBooks() async {
  //   final loadedLocalBooksList = await _loadLocalBooks(); // List<String>
  //   setState(() {
  //     bookPathsList = loadedLocalBooksList;
  //     bookCount = loadedLocalBooksList.length;
  //     isLoadingBooks = false;
  //   });
  // }

  // Future<void> _loadBooks() async {
  //   final paths = await _loadLocalBooks();

  //   final loadedBooks = <Book>[];

  //   for (final path in paths) {
  //     final book = await loadBookMetadata(path);
  //     loadedBooks.add(book);
  //   }

  //   setState(() {
  //     bookPathsList = paths;
  //     books = loadedBooks;
  //     bookCount = loadedBooks.length;
  //     isLoadingBooks = false;
  //   });
  // }

  // Future<void> _loadBooks() async {
  //   print("START loading books");

  //   try {
  //     final paths = await _loadLocalBooks();

  //     print("Found ${paths.length} saved books");

  //     final loadedBooks = <Book>[];

  //     for (final path in paths) {
  //       print("Loading: $path");

  //       try {
  //         final book = await loadBookMetadata(path);

  //         print("Loaded: ${book.title}");

  //         loadedBooks.add(book);
  //       } catch (e) {
  //         print("FAILED TO LOAD: $path");
  //         print("ERROR: $e");
  //       }
  //     }

  //     if (!mounted) return;

  //     setState(() {
  //       bookPathsList = paths;
  //       books = loadedBooks;
  //       bookCount = loadedBooks.length;
  //       isLoadingBooks = false;
  //     });

  //     print("Finished loading books");
  //   } catch (e) {
  //     print("ERROR loading books: $e");

  //     if (!mounted) return;

  //     setState(() {
  //       isLoadingBooks = false;
  //     });
  //   }
  // }

  Future<void> _loadBooks() async {
  try {
    final loadedBooks = await _loadBookMetadata();

    if (!mounted) return;

    setState(() {
      books = loadedBooks;
      bookPathsList =
          loadedBooks.map((book) => book.path).toList();
      bookCount = loadedBooks.length;
      isLoadingBooks = false;
    });
  } catch (e) {
    print("Error loading saved metadata: $e");

    if (!mounted) return;

    setState(() {
      isLoadingBooks = false;
    });
  }
}

  // go over every book inside the deerbooks folder in sharedpreferences/or make a list of all paths
  // extract metadata and idk make a List inside a list<Map<String, String>> ig like title, author, cover etc,
  // pass that list to the bookthumnail.

  // Future<void> fetchBookPathsList() async{
  //   final loadedLocalBooksList = await _loadLocalBooks();

  //   setState(() {
  //     bookPathsList = loadedLocalBooksList;
  //   });
  //   // final prefs = await SharedPreferences.getInstance();
  //   // bookPathList = prefs.getStringList('deerbooks') ?? [];
  // }

  // final List<String> epubxPrint = [];

  // Future<void> testEpubx(String path) async {
  //   final bytes = await File(path).readAsBytes();

  //   final book = await epubx.EpubReader.readBook(bytes);

  //   epubxPrint.add('PATH: $path');
  //   epubxPrint.add('TITLE: ${book.Title}');
  //   epubxPrint.add('AUTHOR: ${book.Author}');
  //   epubxPrint.add('AUTHOR LIST: ${book.AuthorList}');
  //   epubxPrint.add('COVER: ${book.CoverImage}');
  // }

  Future<Book> loadBookMetadata(String path) async {
    final bytes = await File(path).readAsBytes();

    final book = await epubx.EpubReader.readBook(bytes);

    print("TITLE: ${book.Title}");
    print("AUTHOR: ${book.Author}");
    print("COVER: ${book.CoverImage}");
    print("COVER TYPE: ${book.CoverImage.runtimeType}");

    String? coverPath;

    if (book.CoverImage != null) {
      final directory = await getApplicationDocumentsDirectory();

      final booksDirectory =
          Directory('${directory.path}/deerbooks');

      await booksDirectory.create(recursive: true);

      final fileName =
          path.split('/').last.replaceAll('.epub', '');

      final coverFile = File(
        '${booksDirectory.path}/${fileName}_cover.jpg',
      );

      final coverBytes = img.encodeJpg(book.CoverImage!);

      await coverFile.writeAsBytes(coverBytes);

      coverPath = coverFile.path;

      print("Saved cover: $coverPath");
    }

  return Book(
    path: path,
    title: book.Title ?? 'Unknown Title',
    author: book.Author ?? 'Unknown Author',
    coverPath: coverPath,
  );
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
      if (savedPath == null) return;

      await _saveBookPath(savedPath);

      // Parse the EPUB and create our Book object
      // final newBook = await loadBookMetadata(savedPath);
      final newBook = await loadBookMetadata(savedPath);
      await _saveBookMetadata(newBook);

      // update list everytime you add a new book
      setState(() {
        bookPathsList.add(savedPath);
        books.add(newBook);
        bookCount = bookPathsList.length;
      });
    }catch(e){
      print("error $e");
    }
  }

  Future<void> _saveBookMetadata(Book book) async {
  final prefs = await SharedPreferences.getInstance();

  final savedBooks =
      prefs.getStringList('deerbooks_metadata') ?? [];

  savedBooks.add(jsonEncode(book.toJson()));

  await prefs.setStringList(
    'deerbooks_metadata',
    savedBooks,
  );
}

Future<List<Book>> _loadBookMetadata() async {
  final prefs = await SharedPreferences.getInstance();

  final savedBooks =
      prefs.getStringList('deerbooks_metadata') ?? [];

  return savedBooks.map((bookJson) {
    return Book.fromJson(
      jsonDecode(bookJson),
    );
  }).toList();
}

Future<Book> extractBookMetadata(String path) async {
  final bytes = await File(path).readAsBytes();

  final archive = ZipDecoder().decodeBytes(bytes);

  // Find container.xml
  final containerFile = archive.findFile('META-INF/container.xml');

  if (containerFile == null) {
    throw Exception('Invalid EPUB: container.xml not found');
  }

  final containerXml =
      XmlDocument.parse(utf8.decode(containerFile.content));

  // Find the OPF path
  final rootfile = containerXml
      .findAllElements('rootfile')
      .first;

  final opfPath =
      rootfile.getAttribute('full-path');

  if (opfPath == null) {
    throw Exception('Invalid EPUB: OPF path not found');
  }

  // Read the OPF
  final opfFile = archive.findFile(opfPath);

  if (opfFile == null) {
    throw Exception('Invalid EPUB: OPF file not found');
  }

  final opfXml =
      XmlDocument.parse(utf8.decode(opfFile.content));

  final metadata = opfXml.findAllElements('metadata').first;

  final title = metadata
          .findAllElements('title')
          .firstOrNull
          ?.innerText
          .trim() ??
      'Unknown Title';

  final author = metadata
          .findAllElements('creator')
          .firstOrNull
          ?.innerText
          .trim() ??
      'Unknown Author';

  return Book(
    path: path,
    title: title,
    author: author,
  );
}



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

                    // Text("book count: $bookCount")
                    
                    if (isLoadingBooks)
                      const Center(
                        child: CircularProgressIndicator(),
                      )
                    else if (books.isEmpty)
                      HomepageEmptyState(
                        onUploadBook: addBook,
                      )
                    else
                      HomepageBooks(books: books),
                      // Column(
                      //   children: epubxPrint.map((path) {
                      //     final name = path.split('/').last.replaceAll('.epub', '');

                      //     return Text(name);
                      //   }).toList(),
                      // ),
                    
                    GradientButton(
                      label: "Upload Ebook",
                      onPressed: addBook,
                    ),

                    // for (final path in _loadLocalBooks())
                    //   Text(path ?? ''),

                    // bookCount <= 0 
                    // ? HomepageEmptyState()
                    // : HomepageBooks(books: books),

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
            },
            onUploadBook: addBook,
          ),

          // Header
          MainHeaderTab(pageName: "Home",)
        ],
      ),
    );
  }
}

class HomepageEmptyState extends StatelessWidget {
  final VoidCallback onUploadBook;

  const HomepageEmptyState({
    super.key,
    required this.onUploadBook,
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
          // onPressed: () {},
          onPressed: onUploadBook,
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
  final List<Book> books;
  
  const HomepageBooks({
    super.key,
    required this.books,
  });

  @override
  State<HomepageBooks> createState() => _HomepageBooksState();
}

class _HomepageBooksState extends State<HomepageBooks>{
  int showBookclub = 0;
  final ScrollController _bookclubController =  ScrollController();

  // temp books array
  // final List<Map<String, String>> books = [
  //   {
  //     "title":"One Dark Window",
  //     "author":"Rachel Gillig",
  //     "cover":"assets/bookcover.png",
  //   },
  //   {
  //     "title":"You Like It Darker",
  //     "author":"Stephen King",
  //     "cover":"assets/bookcover2.png",
  //   },
  //   {
  //     "title":"Rat Queens",
  //     "author":"Kurtis J. Wiebe",
  //     "cover":"assets/bookcover3.png",
  //   },
  //   {
  //     "title":"House Of Hollow",
  //     "author":"Kurtis J. Wiebe",
  //     "cover":"assets/bookcover4.png",
  //   },
  //   {
  //     "title":"The Likeness",
  //     "author":"Tana French",
  //     "cover":"assets/bookcover5.png",
  //   },
  // ];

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
    // final books = widget.bookPathsList;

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
                itemCount: widget.books.length,
                itemBuilder: (context, index) {
                  final book = widget.books[index];
                  return Padding(
                    padding: EdgeInsetsGeometry.only(
                      left: index == 0 ? 24 : 14,
                    ),
                    child: BookThumbnail(
                      bookTitle: book.title,
                      bookAuthor: book.author,
                      bookCoverURL: book.coverPath ?? '', // we'll handle the cover later
                      progress: 0.6,
                      onClick: () {},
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