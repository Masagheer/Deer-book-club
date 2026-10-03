String formatDate(String? dateString) {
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

  // other


  // String formatDate(String date){
  //   // fetch month
  //   final month = date.substring(5, 7);
  //   // fetch day
  //   final day = date.substring(8, 10);
  //   String? month_string;

  //   switch (month){
  //     case '01': 
  //       month_string = "Jan";
  //       break;
  //     case '02':
  //       month_string = "Feb";
  //       break;
  //     case '03':
  //       month_string = "Mar";
  //       break;
  //     case '04':
  //       month_string = "Apr";
  //       break;
  //     case '05':
  //       month_string = "May";
  //       break;
  //     case '06':
  //       month_string = "Jun";
  //       break;
  //     case '07':
  //       month_string = "Jul";
  //       break;
  //     case '08':
  //       month_string = "Aug";
  //       break;
  //     case '09':
  //       month_string = "Sep";
  //       break;
  //     case '10':
  //       month_string = "Oct";
  //       break;
  //     case '11':
  //       month_string = "Nov";
  //       break;
  //     case '12':
  //       month_string = "Dec";
  //       break;
  //   }

  //   return "${day} ${month_string}";
  // }