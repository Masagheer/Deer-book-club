import 'dart:io';

import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/models/book.dart';
import 'package:deer_bookclub_app/services/network_guard.dart';
import 'current_book_settings_page.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/tiles/stat_item.dart';
// import 'package:deer_bookclub_app/widgets/Fields/textarea_field.dart';
import 'package:deer_bookclub_app/widgets/cards/continue_reading_card.dart';
import 'package:deer_bookclub_app/widgets/headers/footer.dart';
// import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
import 'package:deer_bookclub_app/widgets/cards/members_reading_card.dart';

class CurrentBookPage extends StatefulWidget{
  final String bookclubId;
  final Book currentBook;

  const CurrentBookPage({
    super.key,
    required this.bookclubId,
    required this.currentBook,
  });

  @override
  State<CurrentBookPage> createState() => _CurrentBookState();
}

class _CurrentBookState extends State<CurrentBookPage>{

  String formatCreatedDate(String? dateString) {
    if (dateString == null) {
      return '-';
    }

    try {
      final date = DateTime.parse(dateString);

      return '${date.day} ${_monthName(date.month)}';
    } catch (_) {
      return '-';
    }
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[month - 1];
  }

  Widget _buildBookCover() {
    final coverPath = widget.currentBook.coverPath;
    final coverUrl = widget.currentBook.coverUrl;

    if (coverPath != null && File(coverPath).existsSync()) {
      return Image.file(
        File(coverPath),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildRemoteCover(coverUrl),
      );
    }

    return _buildRemoteCover(coverUrl);
  }

  Widget _buildRemoteCover(String? coverUrl) {
    if (coverUrl == null || coverUrl.isEmpty) {
      return Image.asset('assets/bookcover.png', fit: BoxFit.cover);
    }

    return Image.network(
      coverUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (context, error, stackTrace) =>
          Image.asset('assets/bookcover.png', fit: BoxFit.cover),
    );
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
                top: 70,
                left: 24,
                right: 24,
                bottom: 140,
              ),

              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 20,),
                  Container(
                    width: 180,
                    height: 270,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _buildBookCover(),
                  ),
                  SizedBox(height: 20,),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      StatItem(
                        icon: "assets/svgs/chapter-icon.svg",
                        number: widget.currentBook.chapterCount.toString(), 
                        label: "Chapters"
                      ),

                      StatItem(
                        icon: "assets/svgs/pages-icon.svg",
                        number: "400", 
                        label: "Pages"
                      ),

                      StatItem(
                        number: formatCreatedDate(widget.currentBook.startedAt), 
                        label: "Started"
                      )
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Book plot
                  // Padding(
                  //   padding:
                  //       const EdgeInsets.symmetric(horizontal: 18),

                  //   child: Text(
                  //     "Elspeth needs a monster. The monster might be her. Elspeth Spindle needs more than luck to stay safe in the eerie",
                  //     textAlign: TextAlign.center,
                  //     style: GoogleFonts.breeSerif(
                  //       fontSize: 12,
                  //       color: Colors.black,
                  //     ),
                  //   ),
                  // ),

                  const SizedBox(height: 15),

                  // Divider(
                  //   color: Colors.black.withOpacity(0.1),
                  // ),

                  // const SizedBox(height: 15),

                  // CustomTextareaField(
                  //   label: "Note",
                  //   maxLength: 60,
                  //   height: 50,
                  //   controller: TextEditingController(),
                  // ),

                  const SizedBox(height: 15),

                  // Your reading progress
                  ContinueReadingCard(
                    username: "Mehad",
                    avatarImage: "assets/pfp.png",
                    progress: 0.5,
                  ),

                  const SizedBox(height: 30),

                  for (int i = 0; i < 20; i++) ...[
                    const SizedBox(height: 10),
                    MemberReadingCard(
                      avatarImage: "assets/pfp.png",
                      username: "Mehad",
                      progress: 0.35,
                      badge: true,
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      color: Colors.black.withOpacity(0.05),
                    ),
                  ],

                  Footer(
                    description: "Deleting the Bookclub will delete everything",
                    link: "DNF Book",
                    onTap: () {

                    },
                    spacing: 0,
                  ),

                ],
              ),
            ),
          ),

          // Pinned chapters
          // Padding(
          //   padding: EdgeInsetsGeometry.only(top: 94.1),
          //   child: Container(
          //     width: double.infinity,
          //     height: 40,
          //     decoration: BoxDecoration(
          //       color: Color(0xFFFDE5E6),
          //     ),
          //     child: Center(
          //       child: Text("Required Chapters:  15 to 27 ",
          //       style: GoogleFonts.breeSerif(
          //         color: Colors.black
          //       ),
          //       ),
          //     ),
          //   ),
          // ),
          
          // HEADER
          GoBackHeaderTab(
            pageName: "Current Book",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
            icon: 'assets/svgs/edit_pen.svg',
            onIconPressed: () async {
              final online = await NetworkGuard.ensureOnline(
                context,
                message: 'You\'re not connected to the internet.',
              );

              if (!online || !context.mounted) {
                return;
              }

              final bookWasDeleted = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => CurrentBookSettingsPage(
                    bookclubId: widget.bookclubId,
                    bookclubBookId: widget.currentBook.id!,
                    currentBook: widget.currentBook,
                  ),
                ),
              );

              if (!context.mounted) return;

              if (bookWasDeleted == true) {
                Navigator.pop(context, true);
              }
            },
          ),

        ],
      ),
    );
  }
}