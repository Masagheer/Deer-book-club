import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';


class InviteLink extends StatefulWidget{

  const InviteLink({
    super.key,
  });

  @override
  State<InviteLink> createState() => _InviteLinkState();
}

class _InviteLinkState extends State<InviteLink>{
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    return  GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            copied = true;

            // snackbar
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Copied",
                style: GoogleFonts.figtree(
                  color: Colors.white,
                ),
                ),
                backgroundColor: context.colors.brand,
              )
            );
          });
        },

        child: Padding( padding: EdgeInsets.only(left: 4, right: 4, top: 12, bottom: 12,),
        child:Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              Text(
                "Invite Members via Link",
                style: GoogleFonts.figtree(
                  fontSize: 13,
                  color: context.colors.accent,
                  decoration: TextDecoration.underline,
                  decorationColor:
                      context.colors.brand,
                ),
              ),

              const SizedBox(width: 7),

              copied
              ? Icon(
                Icons.done_all_rounded,
                color: context.colors.accent,
                size: 17,
              )
            : Icon(
                Icons.content_copy_rounded,
                color: context.colors.accent,
                size: 17,
              ),
            ],
          ),
        ),
      );
  }
}