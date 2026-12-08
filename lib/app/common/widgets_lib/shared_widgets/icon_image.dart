import 'package:flutter/material.dart';

class IconImage {
  static Widget named(String name, {double? size}) {
    const baseAssetPath = 'assets/images/profile_page_icons';
    String assetPath = '';
    switch (name) {
      case 'profile_account':
        assetPath = '$baseAssetPath/account.png';
        break;
      case 'my_pickers':
        assetPath = '$baseAssetPath/my_pickers.png';
        break;
      case 'my_picks':
        assetPath = '$baseAssetPath/my_picks.png';
        break;
      case 'my_followers':
        assetPath = '$baseAssetPath/my_followers.png';
        break;
      case 'my_chalk_talks':
        assetPath = '$baseAssetPath/my_chalk_talks.png';
        break;
      case 'rules':
        assetPath = '$baseAssetPath/rules.png';
        break;
      case 'share':
        assetPath = '$baseAssetPath/share.png';
        break;
      case 'help_center':
        assetPath = '$baseAssetPath/help_center.png';
        break;
      case 'logout':
        assetPath = '$baseAssetPath/logout.png';
        break;

      default:
        {
          //statements;
        }
        break;
    }
    return Ink.image(
      image: AssetImage(assetPath),
      width: size ?? 32,
    );
  }
}
