import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';
import 'package:deer_bookclub_app/screens/Notificcations/notifications.dart';
import 'package:deer_bookclub_app/screens/Account/account.dart';

class MainHeaderTab extends StatelessWidget{
  final String pageName;
  final String? avatarUrl;
  final String? avatarFilePath;
  final VoidCallback? onAccountReturned;

  const MainHeaderTab({
    super.key,
    required this.pageName,
    this.avatarUrl,
    this.avatarFilePath,
    this.onAccountReturned,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 20,
            sigmaY: 20,
          ),
          child: Container(
            child: Padding(
              padding: EdgeInsets.only(left: 30, right: 30, top: 40, bottom: 10,),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(context, 
                          MaterialPageRoute(builder: (context) => 
                            NotificationPage()));
                      },
                      child: Container(
                        width: 40,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Color(0xfFE54368).withOpacity(0.1),
                              blurRadius: 20,
                              spreadRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: SvgPicture.asset(
                          'assets/svgs/Bell.svg',
                          width: 24,
                        ),
                      ),
                    ),
                    
                    Text(pageName,
                    style: GoogleFonts.figtree(
                      color: Colors.black,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AccountDetailsPage(),
                        ),
                      ).then((_) => onAccountReturned?.call());
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,

                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10.8,
                            spreadRadius: 0,
                            offset: const Offset(0, 4),
                          )
                        ]
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadiusGeometry.circular(999),
                        child: avatarFilePath != null
                            ? Image.file(
                                File(avatarFilePath!),
                                width: 43,
                                height: 43,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _networkAvatar(),
                              )
                            : avatarUrl != null && avatarUrl!.isNotEmpty
                            ? Image.network(
                                avatarUrl!,
                                width: 43,
                                height: 43,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  'assets/pfp.png',
                                  width: 43,
                                  height: 43,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.asset(
                                'assets/pfp.png',
                                width: 43,
                                height: 43,
                                fit: BoxFit.cover,
                              ),
                      )
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _networkAvatar() {
    return avatarUrl != null && avatarUrl!.isNotEmpty
        ? Image.network(
            avatarUrl!,
            width: 43,
            height: 43,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _defaultAvatar(),
          )
        : _defaultAvatar();
  }

  Widget _defaultAvatar() {
    return Image.asset(
      'assets/pfp.png',
      width: 43,
      height: 43,
      fit: BoxFit.cover,
    );
  }

}