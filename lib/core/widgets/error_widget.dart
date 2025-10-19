
import 'package:flutter/material.dart';

class Error_Widget extends StatelessWidget {
  final VoidCallback? onPress;
  const Error_Widget({super.key, this.onPress});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
       Center(
                child: Text('Something went wrong!!!'),
              ),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
         'something went wrong',
            style: const TextStyle(
                color: Colors.black, fontSize: 20, fontWeight: FontWeight.w700,),
          ),
        ),
        Text(
          'Try Again',
          style: TextStyle(
              color: Colors.grey, fontSize: 18, fontWeight: FontWeight.w500,),
        ),
      ],
    );
  }
}
