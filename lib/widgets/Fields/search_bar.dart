import 'dart:async';

import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

// Searchbar widget
class CustomBookSearchBar extends StatefulWidget {
  final String placeholder;
  final bool filter;
  final List<Book> books;
  final Function(String, List<Book>) onSearch;

  const CustomBookSearchBar({
    super.key,
    required this.placeholder,
    required this.filter,
    required this.books,
    required this.onSearch,
  });

  @override
  State<CustomBookSearchBar> createState() => _CustomBookSearchBarState();
}

class _CustomBookSearchBarState extends State<CustomBookSearchBar> {
  String selectedSort = "Sort by Currently Reading";
  bool active = false;

  // we want to control Textfield so we got the controller which is TextEditingController
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFECF0F3).withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? const Color(0xFFE74265)
              : Colors.black.withOpacity(0.1),
          width: 1.2,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: const Color(0xFFE74265).withOpacity(0.15),
                  blurRadius: 2,
                  offset: const Offset(0, 3),
                ),
              ]
            : [],
      ),
      child: Row(
        children: [
          SvgPicture.asset('assets/svgs/search.svg', width: 18),

          const SizedBox(width: 12),

          Expanded(
            child: TextField(
              // controller so we can clear the TextField when we hit the close icon
              controller: _searchController,
              // onChanged: ((value) => searchBooks(widget.books, value)),
              onChanged: (value) {
                final foundBooks = searchBooks(widget.books, value);
                widget.onSearch(value, foundBooks);

                // change to close icon
                setState(() {
                  active = value.isNotEmpty;
                });
              },
              decoration: InputDecoration(
                hintText: widget.placeholder,
                hintStyle: GoogleFonts.figtree(
                  fontSize: 14,
                  color: const Color(0xFFA2A2A2),
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          // if search bar is active then add a close icon
          active
              ? Container(
                  padding: EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                  child: GestureDetector(
                    onTap: () {
                      print(" HIT! SEARCH BAR SHOULD BE CLEAR NOW");

                      widget.onSearch("", []);
                      // clear the search in Textfield.
                      _searchController.clear();
                      setState(() {
                        active = false;
                      });
                    },
                    child: Icon(Icons.close, color: Color(0xFFE74265)),
                  ),
                )
              : widget.filter
              ? GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (context) {
                        return StatefulBuilder(
                          builder: (context, setModalState) {
                            return Container(
                              height: MediaQuery.of(context).size.height * 0.48,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(30),
                                ),
                              ),

                              child: Column(
                                children: [
                                  const SizedBox(height: 14),
                                  // Header
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "Sort",
                                          style: GoogleFonts.breeSerif(
                                            fontSize: 22,
                                            color: Colors.black,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.pop(context);
                                          },
                                          child: Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF0F0F0),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close,
                                              color: Color(0xFFA2A2A2),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Divider(
                                    height: 1,
                                    color: Colors.black.withOpacity(0.08),
                                  ),

                                  _bookclubSortOption(
                                    title: "Sort by Currently Reading",
                                    selected:
                                        selectedSort ==
                                        "Sort by Currently Reading",
                                    borderOn: true,
                                    onTap: () {
                                      setModalState(() {
                                        selectedSort =
                                            "Sort by Currently Reading";
                                      });
                                    },
                                  ),

                                  _bookclubSortOption(
                                    title: "Sort by Recently Added",
                                    selected:
                                        selectedSort ==
                                        "Sort by Recently Added",
                                    borderOn: true,
                                    onTap: () {
                                      setModalState(() {
                                        selectedSort = "Sort by Recently Added";
                                      });
                                    },
                                  ),

                                  _bookclubSortOption(
                                    title: "Sort by Reading Progress",
                                    selected:
                                        selectedSort ==
                                        "Sort by Reading Progress",
                                    borderOn: true,
                                    onTap: () {
                                      setModalState(() {
                                        selectedSort =
                                            "Sort by Reading Progress";
                                      });
                                    },
                                  ),

                                  _bookclubSortOption(
                                    title: "Sort by Page Count",
                                    selected:
                                        selectedSort == "Sort by Page Count",
                                    borderOn: true,
                                    onTap: () {
                                      setModalState(() {
                                        selectedSort = "Sort by Page Count";
                                      });
                                    },
                                  ),

                                  _bookclubSortOption(
                                    title: "Sort by Alphabetical",
                                    selected:
                                        selectedSort == "Sort by Alphabetical",
                                    borderOn: false,
                                    onTap: () {
                                      setModalState(() {
                                        selectedSort = "Sort by Alphabetical";
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                    child: Image.asset('assets/filter.png', width: 18),
                  ),
                )
              : SizedBox(),
        ],
      ),
    );
  }
}

Widget _bookclubSortOption({
  required String title,
  required VoidCallback onTap,
  required bool borderOn,
  bool selected = false,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      height: 55,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        border: borderOn
            ? Border(bottom: BorderSide(color: Colors.black.withOpacity(0.08)))
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.breeSerif(fontSize: 16, color: Colors.black),
          ),

          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE74265), width: 1.5),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE74265),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    ),
  );
}

List<Book> searchBooks(List<Book> books, String searchWord) {
  // how to grab the searchWord from the search form?
  print(" ❤️ SEARCH WORD:");
  print(searchWord);
  List<Book> foundBooks = [];

  print("📚 BOOK TITLES AVAILABLE:");
  for (final book in books) {
    print(book.title);
    if (book.author.toLowerCase().contains(searchWord.toLowerCase()) ||
        book.title.toLowerCase().contains(searchWord.toLowerCase())) {
      print("📕 BOOKS FOUND:");
      foundBooks.add(book);
      print(book);
    }
  }
  print(" 🟢 BOOKS FOUND:");
  for (final book in foundBooks) {
    print(book.title);
  }

  if (foundBooks.isEmpty) {
    print("empty list");
  }

  return foundBooks;
}

// Bookclub search bar using the same styling as the library search bar.
// Bookclub search bar. Waits until you stop typing before searching,
// so it doesn't hit Supabase on every single keystroke.
class CustomBookclubSearchBar extends StatefulWidget {
  final String placeholder;
  final ValueChanged<String> onSearch;

  const CustomBookclubSearchBar({
    super.key,
    required this.placeholder,
    required this.onSearch,
  });

  @override
  State<CustomBookclubSearchBar> createState() =>
      _CustomBookclubSearchBarState();
}

class _CustomBookclubSearchBarState extends State<CustomBookclubSearchBar> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool active = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => active = value.isNotEmpty);

    _debounce?.cancel();

    // Cleared the text: reset right away, no waiting
    if (value.trim().isEmpty) {
      widget.onSearch('');
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () {
      widget.onSearch(value);
    });
  }

  void _clear() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => active = false);
    widget.onSearch('');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFECF0F3).withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? const Color(0xFFE74265)
              : Colors.black.withOpacity(0.1),
          width: 1.2,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: const Color(0xFFE74265).withOpacity(0.15),
                  blurRadius: 2,
                  offset: const Offset(0, 3),
                ),
              ]
            : [],
      ),
      child: Row(
        children: [
          SvgPicture.asset('assets/svgs/search.svg', width: 18),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                _debounce?.cancel();
                widget.onSearch(value);
              },
              decoration: InputDecoration(
                hintText: widget.placeholder,
                hintStyle: GoogleFonts.figtree(
                  fontSize: 14,
                  color: const Color(0xFFA2A2A2),
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          if (active)
            GestureDetector(
              onTap: _clear,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                child: Icon(Icons.close, color: Color(0xFFE74265)),
              ),
            ),
        ],
      ),
    );
  }
}

// class CustomBookclubSearchBar extends StatefulWidget {
//   final String placeholder;
//   final bool filter;
//   final ValueChanged<String> onSearch;

//   const CustomBookclubSearchBar({
//     super.key,
//     required this.placeholder,
//     required this.filter,
//     required this.onSearch,
//   });

//   @override
//   State<CustomBookclubSearchBar> createState() =>
//       _CustomBookclubSearchBarState();
// }

// class _CustomBookclubSearchBarState extends State<CustomBookclubSearchBar> {
//   String selectedSort = "Sort by Currently Reading";
//   bool active = false;

//   // we want to control Textfield so we got the controller which is TextEditingController
//   final TextEditingController _searchController = TextEditingController();

//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 250),
//       height: 48,
//       padding: const EdgeInsets.symmetric(horizontal: 16),
//       decoration: BoxDecoration(
//         color: const Color(0xFFECF0F3).withOpacity(0.5),
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(
//           color: active
//               ? const Color(0xFFE74265)
//               : Colors.black.withOpacity(0.1),
//           width: 1.2,
//         ),
//         boxShadow: active
//             ? [
//                 BoxShadow(
//                   color: const Color(0xFFE74265).withOpacity(0.15),
//                   blurRadius: 2,
//                   offset: const Offset(0, 3),
//                 ),
//               ]
//             : [],
//       ),
//       child: Row(
//         children: [
//           SvgPicture.asset('assets/svgs/search.svg', width: 18),

//           const SizedBox(width: 12),

//           Expanded(
//             child: TextField(
//               // controller so we can clear the TextField when we hit the close icon
//               controller: _searchController,
//               onChanged: (value) {
//                 debugPrint('BOOKCLUB SEARCH INPUT: "$value"');
//                 widget.onSearch(value);

//                 // change to close icon
//                 setState(() {
//                   active = value.isNotEmpty;
//                 });
//               },
//               decoration: InputDecoration(
//                 hintText: widget.placeholder,
//                 hintStyle: GoogleFonts.figtree(
//                   fontSize: 14,
//                   color: const Color(0xFFA2A2A2),
//                 ),
//                 border: InputBorder.none,
//               ),
//             ),
//           ),
//           // if search bar is active then add a close icon
//           active
//               ? Container(
//                   padding: EdgeInsets.symmetric(horizontal: 7, vertical: 10),
//                   child: GestureDetector(
//                     onTap: () {
//                       print(" HIT! SEARCH BAR SHOULD BE CLEAR NOW");

//                       widget.onSearch("");
//                       // clear the search in Textfield.
//                       _searchController.clear();
//                       setState(() {
//                         active = false;
//                       });
//                     },
//                     child: Icon(Icons.close, color: Color(0xFFE74265)),
//                   ),
//                 )
//               : widget.filter
//               ? GestureDetector(
//                   onTap: () {
//                     showModalBottomSheet(
//                       context: context,
//                       backgroundColor: Colors.transparent,
//                       isScrollControlled: true,
//                       builder: (context) {
//                         return StatefulBuilder(
//                           builder: (context, setModalState) {
//                             return Container(
//                               height: MediaQuery.of(context).size.height * 0.48,
//                               decoration: const BoxDecoration(
//                                 color: Colors.white,
//                                 borderRadius: BorderRadius.vertical(
//                                   top: Radius.circular(30),
//                                 ),
//                               ),

//                               child: Column(
//                                 children: [
//                                   const SizedBox(height: 14),
//                                   // Header
//                                   Padding(
//                                     padding: const EdgeInsets.symmetric(
//                                       horizontal: 24,
//                                       vertical: 10,
//                                     ),
//                                     child: Row(
//                                       mainAxisAlignment:
//                                           MainAxisAlignment.spaceBetween,
//                                       children: [
//                                         Text(
//                                           "Sort",
//                                           style: GoogleFonts.breeSerif(
//                                             fontSize: 22,
//                                             color: Colors.black,
//                                           ),
//                                         ),
//                                         GestureDetector(
//                                           onTap: () {
//                                             Navigator.pop(context);
//                                           },
//                                           child: Container(
//                                             width: 42,
//                                             height: 42,
//                                             decoration: BoxDecoration(
//                                               color: const Color(0xFFF0F0F0),
//                                               shape: BoxShape.circle,
//                                             ),
//                                             child: const Icon(
//                                               Icons.close,
//                                               color: Color(0xFFA2A2A2),
//                                             ),
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                   Divider(
//                                     height: 1,
//                                     color: Colors.black.withOpacity(0.08),
//                                   ),

//                                   _sortOption(
//                                     title: "Sort by Currently Reading",
//                                     selected:
//                                         selectedSort ==
//                                         "Sort by Currently Reading",
//                                     borderOn: true,
//                                     onTap: () {
//                                       setModalState(() {
//                                         selectedSort =
//                                             "Sort by Currently Reading";
//                                       });
//                                     },
//                                   ),

//                                   _sortOption(
//                                     title: "Sort by Recently Added",
//                                     selected:
//                                         selectedSort ==
//                                         "Sort by Recently Added",
//                                     borderOn: true,
//                                     onTap: () {
//                                       setModalState(() {
//                                         selectedSort = "Sort by Recently Added";
//                                       });
//                                     },
//                                   ),

//                                   _sortOption(
//                                     title: "Sort by Reading Progress",
//                                     selected:
//                                         selectedSort ==
//                                         "Sort by Reading Progress",
//                                     borderOn: true,
//                                     onTap: () {
//                                       setModalState(() {
//                                         selectedSort =
//                                             "Sort by Reading Progress";
//                                       });
//                                     },
//                                   ),

//                                   _sortOption(
//                                     title: "Sort by Page Count",
//                                     selected:
//                                         selectedSort == "Sort by Page Count",
//                                     borderOn: true,
//                                     onTap: () {
//                                       setModalState(() {
//                                         selectedSort = "Sort by Page Count";
//                                       });
//                                     },
//                                   ),

//                                   _sortOption(
//                                     title: "Sort by Alphabetical",
//                                     selected:
//                                         selectedSort == "Sort by Alphabetical",
//                                     borderOn: false,
//                                     onTap: () {
//                                       setModalState(() {
//                                         selectedSort = "Sort by Alphabetical";
//                                       });
//                                     },
//                                   ),
//                                 ],
//                               ),
//                             );
//                           },
//                         );
//                       },
//                     );
//                   },
//                   child: Container(
//                     padding: EdgeInsets.symmetric(horizontal: 7, vertical: 10),
//                     child: Image.asset('assets/filter.png', width: 18),
//                   ),
//                 )
//               : SizedBox(),
//         ],
//       ),
//     );
//   }
// }

Widget _sortOption({
  required String title,
  required VoidCallback onTap,
  required bool borderOn,
  bool selected = false,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      height: 55,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        border: borderOn
            ? Border(bottom: BorderSide(color: Colors.black.withOpacity(0.08)))
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.breeSerif(fontSize: 16, color: Colors.black),
          ),

          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE74265), width: 1.5),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE74265),
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    ),
  );
}
