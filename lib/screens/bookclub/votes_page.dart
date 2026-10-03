// import 'package:deer_bookclub_app/widgets/cards/book_thumbnail.dart';
// import 'package:flutter/material.dart';
// import 'bookclub_settings_page.dart';
// import 'package:deer_bookclub_app/widgets/headers/go_back_header_tab.dart';

// class VotesPage extends StatelessWidget{

//   int members = 5;

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       body: Stack(
//         children: [

//           SafeArea(
//             child: SingleChildScrollView(
//               child: Column(
//                 children: [
//                   SizedBox(height: 40,),
//                   SizedBox(
//                     width: double.infinity,
//                     // child: Text("Book Poll"),
//                   ),

//                   //books 
//                   Padding(
//                     padding: EdgeInsetsGeometry.only(
//                       top: 20,
//                       left: 30, 
//                       right: 30
//                     ),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         BookThumbnail(
//                           bookPath: "",
//                           bookTitle: "One Dark Window", 
//                           bookAuthor: "Rachel Gillig", 
//                           bookCoverURL: "assets/bookcover.png",
//                           bookSize: "small",
//                           onClick: () {
                            
//                           },
//                         ),
//                         SizedBox(height: 50,),
//                         // voters
//                         MemberManageCard(
//                           username: "Mehad", 
//                           avatarImage: "assets/pfp.png", 
//                           actions: false, 
//                           badge: true,
//                         ),
//                         const SizedBox(height: 10),
//                         Divider(
//                             color: Colors.black.withOpacity(0.05),
//                         ),

//                         // members card
//                         for (int i = 0; i <= members; i++)...[
//                           const SizedBox(height: 10),
//                           MemberManageCard(
//                             username: "Mehad", 
//                             avatarImage: "assets/pfp.png", 
//                             actions: false, 
//                             badge: false,
//                           ),
//                           const SizedBox(height: 10),
//                           Divider(
//                             color: Colors.black.withOpacity(0.05),
//                           ),
//                         ],

//                         SizedBox(height: 50,),

//                         BookThumbnail(
//                           bookPath: "",
//                           bookTitle: "One Dark Window", 
//                           bookAuthor: "Rachel Gillig", 
//                           bookCoverURL: "assets/bookcover.png",
//                           bookSize: "small",
//                           onClick: () {
                            
//                           },

//                         ),
//                         SizedBox(height: 50,),
//                         // voters
//                         MemberManageCard(
//                           username: "Mehad", 
//                           avatarImage: "assets/pfp.png", 
//                           actions: false, 
//                           badge: true,
//                         ),
//                         const SizedBox(height: 10),
//                         Divider(
//                             color: Colors.black.withOpacity(0.05),
//                         ),

//                         // members card
//                         for (int i = 0; i <= members; i++)...[
//                           const SizedBox(height: 10),
//                           MemberManageCard(
//                             username: "Mehad", 
//                             avatarImage: "assets/pfp.png", 
//                             actions: false, 
//                             badge: false,
//                           ),
//                           const SizedBox(height: 10),
//                           Divider(
//                             color: Colors.black.withOpacity(0.05),
//                           ),
//                         ],

//                         SizedBox(height: 50,),

//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           // HEADER
//           GoBackHeaderTab(
//             pageName: "Book Poll Votes",
//             goBackLabel: "Go Back",
//             onPressed: () {
//               Navigator.pop(context);
//             },
//           ),
//         ],
//       ),
//     );
//   }
// }