import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

const brandGold = AppColors.brandGoldColor;
const white = AppColors.white;
const grey = AppColors.grey;
const lightBlue = AppColors.lightblue;
const lightGrey = AppColors.lightGrey;
const black = AppColors.textColor;
const black2 = AppColors.textColor;
const black60 = AppColors.black60; 
const black90 = AppColors.black90;
const blackDark = AppColors.black;
const green = AppColors.green;
const maroon = AppColors.black;
const brandPrimaryColor = AppColors.brandPrimaryColor;
const halfWhite = AppColors.bodyTextColor;
const primaryText = AppColors.bodyTextColor;
const secondaryText = AppColors.secondaryTextColor;

const regular = AppFonts.fontWeightRegular;
const semiBold = AppFonts.fontWeightSemibold;
const bold = AppFonts.fontWeightBold;
const extraBold = AppFonts.fontWeightExtraBold;
const thin = AppFonts.fontWeightThin;

const fwbold = TextStyle(fontWeight: extraBold);
const fwsemibold = TextStyle(fontWeight: semiBold);

const appBarTitleStyle = AppTextStyle(20, semiBold, lightBlue);

const titleStyle = AppTextStyle(32, regular, brandGold);
const titleMediumStyle = AppTextStyle(28, regular, white);
const titleXMediumStyle = AppTextStyle(16, semiBold, primaryText);
const textSmallMediumStyle = AppTextStyle(22, regular, white);
const subtitleStyle = AppTextStyle(20, regular, white);

const profileUserNameStyle = AppTextStyle(24, bold, AppColors.white);

const headingStyle = AppTextStyle(16, regular, white);
const f14RegularWhite = AppTextStyle(14, regular, white);
const f14RegularHalfWhite = AppTextStyle(14, regular, halfWhite);
const f15RegularHalfWhite = AppTextStyle(15, regular, halfWhite);
const f16RegularWhite = AppTextStyle(16, regular, white);
const f18RegularWhite = AppTextStyle(18, regular, white);
const f18RegularHalfWhite = AppTextStyle(18, regular, halfWhite);

const f10RegularBlack = AppTextStyle(10, regular, black);
const f10RegularGrey = AppTextStyle(10, regular, grey);
const f10SemiBrandColor = AppTextStyle(10, semiBold, brandPrimaryColor);
const f12SemiboldBrand = AppTextStyle(12, semiBold, brandPrimaryColor);
const f12SemiboldSecondary = AppTextStyle(12, semiBold, secondaryText);
const f12SemiboldBlack = AppTextStyle(12, semiBold, black);
const f12BoldBlack = AppTextStyle(12, bold, black);

const f12Regular = AppTextStyle(12, regular, secondaryText);
const textRegular = AppTextStyle(12, regular, secondaryText);

const f12RegularBlack = AppTextStyle(12, regular, black);
const f12RegularBlack2 = AppTextStyle(12, regular, black2);
const f12RegularGrey = AppTextStyle(12, regular, grey);
const f13RegularBlack = AppTextStyle(13, regular, black);
const f13RegularWhite = AppTextStyle(13, regular, white);
const f13RegularBlack60 = AppTextStyle(13, regular, black60);
const f14RegularBlack = AppTextStyle(14, regular, black);
const f14RegularBlackDark = AppTextStyle(14, regular, blackDark);
const f14RegularSemiboldBlack = AppTextStyle(14, semiBold, blackDark);

const f14SemiboldBlack = AppTextStyle(14, semiBold, black);
const f14SemiboldBlackDark = AppTextStyle(14, semiBold, blackDark);
const f14SemiboldBlack2 = AppTextStyle(14, semiBold, black2);
const f14SemiboldGrey = AppTextStyle(14, semiBold, grey);
const f14ExtraBoldBlackDark = AppTextStyle(14, extraBold, blackDark);
const f14RegularGrey = AppTextStyle(14, regular, grey);
const f14RegularLightGrey = AppTextStyle(14, regular, grey);
const f16RegularGrey = AppTextStyle(16, regular, grey);
const f16SemiBoldGrey = AppTextStyle(16, semiBold, grey);
const f16SemiBoldWhite = AppTextStyle(16, semiBold, white);
const f16RegularBlack = AppTextStyle(16, regular, black);
const f16SemiboldBlack = AppTextStyle(16, semiBold, black);
const f16SemiboldBlack2 = AppTextStyle(16, semiBold, black2);
const f16BoldBlackDark = AppTextStyle(16, bold, blackDark);
const f16ExtraboldBlack2 = AppTextStyle(16, extraBold, black2);
const f18SemiboldBlackDark = AppTextStyle(18, semiBold, blackDark);
const f20RegularGrey = AppTextStyle(20, regular, grey);
const f20RegularBlack2 = AppTextStyle(20, regular, black2);
const f20RegularBlackDark = AppTextStyle(20, regular, black2);
const f20SemiboldBlackDark = AppTextStyle(20, semiBold, blackDark);
const f22SemiboldBlack = AppTextStyle(22, semiBold, black);
const f24SemiboldBlack = AppTextStyle(24, semiBold, blackDark);
const f24SemiboldBlackDark = AppTextStyle(24, semiBold, blackDark);
const f24ExtraboldBlackDark = AppTextStyle(24, extraBold, blackDark);
const f28ExtraboldBlackDark = AppTextStyle(28, extraBold, blackDark);
const f45RegularBlackDark = AppTextStyle(45, regular, blackDark);
const f45RegularLightGrey = AppTextStyle(45, regular, lightGrey);

const f14Link = AppTextStyle(14, regular, brandPrimaryColor,
    decoration: TextDecoration.underline);
const f16SemiBoldLink = AppTextStyle(16, semiBold, brandPrimaryColor,
    decoration: TextDecoration.underline);
const f16SemiBoldLinkWhite =
    AppTextStyle(16, semiBold, white, decoration: TextDecoration.underline);
const f14SemiBoldLink = AppTextStyle(14, semiBold, brandPrimaryColor,
    decoration: TextDecoration.underline);

const menuRowSubTextMaroon = AppTextStyle(14, regular, maroon);
const menuRowSubTextGreen = AppTextStyle(14, regular, green);

const f16RegularGold = AppTextStyle(16, regular, AppColors.brandGoldColor);

const f12RegularWhite = AppTextStyle(12, thin, AppColors.white);
const f15RegularGold = AppTextStyle(15, regular, AppColors.brandGoldColor);
const f14RegularGold = AppTextStyle(14, FontWeight.w600, AppColors.orangeGold);
const f20RegularGold = AppTextStyle(20, regular, AppColors.brandGoldColor);
const f24Regular = AppTextStyle(24, regular, AppColors.lightblue);
const f28Regular = AppTextStyle(28, regular, AppColors.lightblue);
const f12RegularGold = AppTextStyle(12, thin, AppColors.brandGoldColor);
const f13RegularGold = AppTextStyle(13, thin, AppColors.brandGoldColor);
const f12Thin = AppTextStyle(12, thin, AppColors.chipLabel);
// const f12Regular = AppTextStyle(12, regular, AppColors.chipLabel);
const f14Regular = AppTextStyle(14, regular, AppColors.chipLabel);
const f14Thin = AppTextStyle(14, thin, AppColors.white);

// specific STyles

final statsLabelStyle = f14RegularWhite.copyWith(
    color: AppColors.lightblue, fontSize: 15, fontWeight: FontWeight.w500);

final statsDataStyle = f14RegularWhite.copyWith(
    color: AppColors.brandGoldColor, fontSize: 15, fontWeight: FontWeight.w600);
const f10BodyText = AppTextStyle(10, FontWeight.w500, AppColors.bodyTextColor);
const f11BodyText = AppTextStyle(11, FontWeight.w500, AppColors.bodyTextColor);
const f12ThinBodyText =
    AppTextStyle(12, FontWeight.w400, AppColors.bodyTextColor);
const f11BoldBodyText =
    AppTextStyle(11, FontWeight.w700, AppColors.bodyTextColor);
const f14BoldBodyText =
    AppTextStyle(14, FontWeight.w700, AppColors.bodyTextColor);
const f16BodyText = AppTextStyle(16, FontWeight.w600, AppColors.bodyTextColor);
const f12BodyText = AppTextStyle(12, FontWeight.w600, AppColors.bodyTextColor);
const f10lightblue = AppTextStyle(10, FontWeight.w400, AppColors.lightBlueText);
const f11lightblue = AppTextStyle(11, FontWeight.w400, AppColors.lightBlueText);
const f10SemiBoldlightblue =
    AppTextStyle(11, FontWeight.w500, AppColors.lightBlueText);
const f14orangegold = AppTextStyle(14, FontWeight.w700, AppColors.orangeGold);
const f12BoldBodyText =
    AppTextStyle(12, FontWeight.w700, AppColors.bodyTextColor);
const noPicksText = AppTextStyle(14, FontWeight.w500, AppColors.noPicksColor);

class AppTextStyle extends TextStyle {
  const AppTextStyle(
    double fontSize,
    FontWeight fontWeight,
    Color color, {
    TextDecoration decoration = TextDecoration.none,
  }) : super(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          decoration: decoration,
        );
}
