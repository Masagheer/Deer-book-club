import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';
import 'package:deer_bookclub_app/widgets/empty_state.dart';

class NotificationPage extends StatefulWidget{

  const NotificationPage({
    super.key,
  });

  @override
  State<NotificationPage> createState() => _NotificationState();
}

class _NotificationState extends State<NotificationPage>{
  bool notifications = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SafeArea(
            child: 
            notifications
            ? SingleChildScrollView(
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
                    child:  Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          NotificationCard(
                            title: "New member request",
                            paragraph: "A user by the name of “OlaH” wants to join\n your “Deer Bookclub” group ",
                            firstAction: "View Profile",
                            actionsOn: true,
                          ),
                          Divider(
                            color: Color(0xFFE6E6E6),
                          ),

                          NotificationCard(
                            title: "New Book Submission",
                            paragraph: "A member of your “Deer Bookclub” by the\n name of “Samara” wants to add a book",
                            firstAction: "View Book",
                            secondAction: "View Profile",
                            actionsOn: true,
                          ),
                          Divider(
                            color: Color(0xFFE6E6E6),
                          ),

                          NotificationCard(
                            title: "Your request has been accepted",
                            paragraph: "You are now a member of the “Deer \nBookclub”",
                            firstAction: "View Bookclub",
                            actionsOn: false,
                          ),
                          Divider(
                            color: Color(0xFFE6E6E6),
                          ),

                          NotificationCard(
                            title: "a new book has been selected",
                            paragraph: "You are now a member of the “Deer \nBookclub”",
                            firstAction: "Go to Bookclub",
                          ),
                          Divider(
                            color: Color(0xFFE6E6E6),
                          ),

                          NotificationCard(
                            title: "you have been promoted to admin",
                            paragraph: "You are now a member of the “Deer \nBookclub”",
                            secondAction: "Go to Bookclub",
                          ),
                          Divider(
                            color: Color(0xFFE6E6E6),
                          ),
                      ],
                    )
                    // : SizedBox(
                    //   height: MediaQuery.of(context).size.height * 0.7,
                    //   child: Center(
                    //     child: Padding(padding: EdgeInsetsGeometry.symmetric(horizontal: 50),
                    //       child: EmptyState(
                    //           message: "You’re all caught up", 
                    //           imageURL: 'assets/empty_states/No_notification_empty_state.png',
                    //         ),
                    //       ),
                    //   ),
                    // ),
                  ),
                ],
              ),
            )
            : Container(
                width: double.infinity,
                height: double.infinity,
                child: Center(
                  child: Padding(padding: EdgeInsetsGeometry.only(right: 50, left: 50, top: 250),
                  child: EmptyState(
                    message: "You’re all caught up", 
                    imageURL: 'assets/empty_states/No_notification_empty_state.png',
                  ),
                  ),
                ),
              )
            )
            ,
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

class NotificationCard extends StatefulWidget{
  final String title;
  final String paragraph;
  final String? firstAction;
  final String? secondAction;
  final bool? actionsOn;

  const NotificationCard({
    super.key,
    required this.title,
    required this.paragraph,
    this.firstAction,
    this.secondAction,
    this.actionsOn,
  });

  @override
  State<NotificationCard> createState() => NotificationState();
}

class NotificationState extends State<NotificationCard>{
  String capitalize(String title){
    return title.split(' ').map((word) => word.isEmpty ? word : word[0].toUpperCase() + word.substring(1).toLowerCase()).join(' ');
  }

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

                        GestureDetector(
                          onTap: (){},
                          child: Text(
                            capitalize(widget.title),
                            style: GoogleFonts.breeSerif(
                              fontSize: 14,
                            ),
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

                    GestureDetector(
                      onTap: () {
                        
                      },
                      child: Text(
                        widget.paragraph,
                        style: GoogleFonts.figtree(
                          fontSize: 12,
                          color: Color(0xFFA2A2A2),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [

                            widget.firstAction != null
                            ? GestureDetector(
                              onTap: () {
                                
                              },
                              child: Text(widget.firstAction!,
                                style: GoogleFonts.figtree(
                                  fontSize: 14,
                                  color: Color(0xFFE74265),
                                ),
                              )
                            )
                            : SizedBox() 
                            ,
                            
                            widget.firstAction != null ? SizedBox(width: 15) : SizedBox(),


                            widget.secondAction != null
                            ? GestureDetector(
                              onTap: () {
                                
                              },
                              child: Text(widget.secondAction!,
                                style: GoogleFonts.figtree(
                                  fontSize: 14,
                                  color: Color(0xFFE74265),
                                ),
                              ),
                            )
                            : SizedBox()
                            ,
                          ],
                        ),

                        widget.actionsOn != null && widget.actionsOn == true
                        ? Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                
                              },
                              child: Text("Approve",
                                style: GoogleFonts.figtree(
                                  fontSize: 14,
                                  color: Color(0xFFE74265),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            
                            SizedBox(width: 15),

                            GestureDetector(
                              onTap: () {
                                
                              },
                              child: Text("Deny",
                                style: GoogleFonts.figtree(
                                  fontSize: 14,
                                  color: Color(0xFFE74265),
                                ),
                              ),
                            ),
                            
                          ],
                        )
                        :
                        SizedBox()
                        ,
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

