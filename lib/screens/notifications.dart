import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';

class NotificationPage extends StatefulWidget{

  const NotificationPage({
    super.key,
  });

  @override
  State<NotificationPage> createState() => _NotificationState();
}

class _NotificationState extends State<NotificationPage>{
  int requests = 1;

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
                      // left: 30, 
                      // right: 30
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // members card
                        for (int i = 0; i <= requests; i++)...[
                          PendingRequestCard(),
                          Divider(
                            color: Color(0xFFE6E6E6),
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
            pageName: "Notifications",
            goBackLabel: "Go Back",
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

class PendingRequestCard extends StatefulWidget{
  // final String title;
  // final String paragraph;
  // final String anotherAction;
  // final bool actionsOn;

  const PendingRequestCard({
    super.key,
  });

  @override
  State<PendingRequestCard> createState() => _PendingRequestCardState();
}

class _PendingRequestCardState extends State<PendingRequestCard>{

  @override
  Widget build(BuildContext context) {
    return 
    Padding(padding: EdgeInsetsGeometry.only(top: 5, bottom: 5, right:30, left: 30),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [

                        Text(
                          "New Book Submission",
                          style: GoogleFonts.breeSerif(
                            fontSize: 14,
                          ),
                        ),

                        Text(
                          "23 hrs",
                          style: GoogleFonts.figtree(
                            fontSize: 12,
                            color: Color(0xFFA2A2A2),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'A member of your “Deer Bookclub” by the\n name of “Samara” wants to add a book',
                      style: GoogleFonts.figtree(
                        fontSize: 12,
                        color: Color(0xFFA2A2A2),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text("View Book",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: Color(0xFFE74265),
                            ),
                            ),
                            SizedBox(width: 15),
                            Text("View Profile",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: Color(0xFFE74265),
                            ),
                            ),
                          ],
                        ),

                        Row(
                          children: [
                            Text("Approve",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: Color(0xFFE74265),
                              fontWeight: FontWeight.bold,
                            ),
                            ),
                            SizedBox(width: 15),
                            Text("Deny",
                            style: GoogleFonts.figtree(
                              fontSize: 14,
                              color: Color(0xFFE74265),
                            ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // const SizedBox(height: 10),
          // Divider(
          //   color: Colors.black.withOpacity(0.05),
          // ),
        ],
      ),
    );
  }
}