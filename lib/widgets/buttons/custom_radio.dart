import 'package:flutter/material.dart';
import 'package:deer_bookclub_app/widgets/theme/app_colors.dart';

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
                color: context.colors.brand,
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
                  color: context.colors.page,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}