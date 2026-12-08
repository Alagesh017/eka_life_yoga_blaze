import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../app/common/utils/app_bottom_sheet.dart';
import '../../../app/core/config/globals.dart';
import '../../../core/theme/app_colors.dart';
import '../../home_screen/view/helpers/home_screen_theme.dart';
import '../../../utils/validations/validator.dart';
import '../../bodyshapepage/model/body_shape_model.dart';
import 'profile_info_row.dart';

String resolveDisplayName(Map<String, dynamic> userData) {
  bool looksLikeEmail(String s) => s.contains('@') && s.contains('.');

  String pick(dynamic v) {
    final s = v?.toString().trim() ?? '';
    if (s.isEmpty || looksLikeEmail(s)) return '';
    return s;
  }

  for (final key in ['username', 'full_name']) {
    final v = pick(userData[key]);
    if (v.isNotEmpty) return v;
  }

  final prefs = Globals.sharedPreferences;
  for (final key in ['full_name', 'username']) {
    final v = pick(prefs.getString(key));
    if (v.isNotEmpty) return v;
  }

  final emailLike = userData['user_id']?.toString() ??
      userData['email']?.toString() ??
      prefs.getString('email') ??
      '';
  if (emailLike.contains('@')) return emailLike.split('@').first;
  return '';
}

class ProfileBodyController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final usernameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final dobCtrl = TextEditingController();
  final heightCtrl = TextEditingController();
  final weightCtrl = TextEditingController();
  final bmiCtrl = TextEditingController();
  final bmrCtrl = TextEditingController();

  final gender = 'male'.obs;
  final bodyShape = RxnString();
  final revision = 0.obs;
  DateTime? dobRaw;
  Map<String, dynamic> _original = {};
  int? _lastSeedHash;

  final DateFormat _apiFmt = DateFormat('yyyy-MM-dd');
  final DateFormat _uiFmt = DateFormat('dd/MM/yyyy');

  List<BodyShape> get bodyShapes =>
      gender.value == 'female' ? femaleBodyShapes : maleBodyShapes;

  List<String> get bodyShapeOptions =>
      bodyShapes.map((s) => s.name).toList();

  String get bmiDisplay =>
      bmiCtrl.text.isNotEmpty ? bmiCtrl.text : '—';

  String get bmrDisplay =>
      bmrCtrl.text.isNotEmpty ? '${bmrCtrl.text} kcal' : '—';

  void resetSeed() => _lastSeedHash = null;

  void seedFromUser(Map<String, dynamic> userData) {
    final hash = userData.hashCode;
    if (_lastSeedHash == hash) return;
    _lastSeedHash = hash;
    _original = userData;

    usernameCtrl.text = resolveDisplayName(userData);
    phoneCtrl.text = userData['phone_number']?.toString() ?? '';
    gender.value =
        (userData['gender']?.toString().toLowerCase() == 'female')
            ? 'female'
            : 'male';

    final dobStr = userData['dob']?.toString();
    if (dobStr != null && dobStr.isNotEmpty) {
      try {
        dobRaw = DateTime.parse(dobStr);
        dobCtrl.text = _uiFmt.format(dobRaw!);
      } catch (_) {
        try {
          dobRaw = _apiFmt.parseStrict(dobStr);
          dobCtrl.text = _uiFmt.format(dobRaw!);
        } catch (_) {
          dobRaw = null;
          dobCtrl.text = '';
        }
      }
    } else {
      dobRaw = null;
      dobCtrl.text = '';
    }

    heightCtrl.text = _numStr(userData['height']);
    weightCtrl.text = _numStr(userData['weight']);
    var current = userData['body_shape']?.toString();
    if (current == 'Trapezoid') current = 'Inverted Triangle';
    bodyShape.value =
        bodyShapeOptions.contains(current) ? current : null;
    _recomputeVitals(fallbackBmi: userData['BMI'], fallbackBmr: userData['BMR']);
    revision.value++;
  }

  String _numStr(dynamic v) {
    if (v == null) return '';
    if (v is num) return v.toString();
    return v.toString();
  }

  int? _computeAge(DateTime? dob) {
    if (dob == null) return null;
    final now = DateTime.now();
    var age = now.year - dob.year;
    final hasHadBirthday = (now.month > dob.month) ||
        (now.month == dob.month && now.day >= dob.day);
    if (!hasHadBirthday) age -= 1;
    return age;
  }

  void _recomputeVitals({dynamic fallbackBmi, dynamic fallbackBmr}) {
    final hCm = double.tryParse(heightCtrl.text.trim());
    final wKg = double.tryParse(weightCtrl.text.trim());
    final age = _computeAge(dobRaw);

    if (hCm != null && hCm > 0 && wKg != null && wKg > 0) {
      final bmi = wKg / ((hCm / 100) * (hCm / 100));
      bmiCtrl.text = bmi.isFinite ? bmi.toStringAsFixed(1) : '';
    } else if (fallbackBmi != null) {
      final b = fallbackBmi is num
          ? fallbackBmi.toDouble()
          : double.tryParse(fallbackBmi.toString());
      bmiCtrl.text = (b != null && b > 0) ? b.toStringAsFixed(1) : '';
    } else {
      bmiCtrl.text = '';
    }

    if (hCm != null && hCm > 0 && wKg != null && wKg > 0 && age != null && age >= 0) {
      final base = 10 * wKg + 6.25 * hCm - 5 * age;
      final bmr = (gender.value == 'female') ? (base - 161.0) : (base + 5.0);
      bmrCtrl.text = bmr.isFinite ? bmr.toStringAsFixed(1) : '';
    } else if (fallbackBmr != null) {
      final b = fallbackBmr is num
          ? fallbackBmr.toDouble()
          : double.tryParse(fallbackBmr.toString());
      bmrCtrl.text = (b != null && b > 0) ? b.toStringAsFixed(1) : '';
    } else {
      bmrCtrl.text = '';
    }
  }

  void onMetricChanged() {
    _recomputeVitals();
    revision.value++;
  }

  Future<void> pickDob(BuildContext context) async {
    final today = DateTime.now();
    final maxDate = DateTime(today.year - 1, today.month, today.day);
    final initial = dobRaw ?? maxDate;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showAppModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        var selected = initial;
        return BottomSheetSafeBody(
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(selected),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: isDark ? Brightness.dark : Brightness.light,
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: selected,
                      minimumDate: DateTime(1900, 1, 1),
                      maximumDate: maxDate,
                      onDateTimeChanged: (dt) => selected = dt,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) {
      dobRaw = picked;
      dobCtrl.text = _uiFmt.format(picked);
      onMetricChanged();
    }
  }

  bool validateAndSave(bool isEditing) {
    if (!isEditing) return true;
    final ok = formKey.currentState?.validate() ?? true;
    if (ok) formKey.currentState?.save();
    return ok;
  }

  String _normalizePhone(String s) {
    final t = s.trim();
    if (t.isEmpty) return '';
    final hasPlus = t.startsWith('+');
    final digits = t.replaceAll(RegExp(r'\D'), '');
    return hasPlus ? '+$digits' : digits;
  }

  Map<String, dynamic> collectChanges() {
    onMetricChanged();
    final out = <String, dynamic>{};
    void putIfChanged(String key, dynamic current, dynamic original) {
      if (current is String && original is String) {
        if (current.trim() != original.trim()) out[key] = current.trim();
      } else if (current is num && original is num) {
        if (current != original) out[key] = current;
      } else if (current != original) {
        out[key] = current;
      }
    }

    putIfChanged(
      'username',
      usernameCtrl.text.trim(),
      resolveDisplayName(_original),
    );
    putIfChanged(
      'phone_number',
      _normalizePhone(phoneCtrl.text),
      _original['phone_number']?.toString(),
    );
    putIfChanged(
      'gender',
      gender.value,
      (_original['gender']?.toString().toLowerCase() == 'female')
          ? 'female'
          : 'male',
    );
    putIfChanged(
      'height',
      double.tryParse(heightCtrl.text.trim()),
      _original['height'] is num
          ? (_original['height'] as num).toDouble()
          : double.tryParse(_original['height']?.toString() ?? ''),
    );
    putIfChanged(
      'weight',
      double.tryParse(weightCtrl.text.trim()),
      _original['weight'] is num
          ? (_original['weight'] as num).toDouble()
          : double.tryParse(_original['weight']?.toString() ?? ''),
    );
    final bmiVal = double.tryParse(bmiCtrl.text.trim());
    if (bmiVal != null) putIfChanged('BMI', bmiVal, _original['BMI']);
    final bmrVal = double.tryParse(bmrCtrl.text.trim());
    if (bmrVal != null) putIfChanged('BMR', bmrVal, _original['BMR']);
    putIfChanged(
      'body_shape',
      bodyShape.value,
      _original['body_shape']?.toString(),
    );
    final dobWire = dobCtrl.text.trim().isEmpty
        ? null
        : _apiFmt.format(dobRaw ?? DateTime.now());
    putIfChanged('dob', dobWire, _original['dob']);
    final age = _computeAge(dobRaw);
    if (age != null) putIfChanged('age', age, _original['age']);
    return out;
  }

  @override
  void onClose() {
    usernameCtrl.dispose();
    phoneCtrl.dispose();
    dobCtrl.dispose();
    heightCtrl.dispose();
    weightCtrl.dispose();
    bmiCtrl.dispose();
    bmrCtrl.dispose();
    super.onClose();
  }
}

class ProfileBody extends StatelessWidget {
  const ProfileBody({
    super.key,
    required this.userData,
    required this.isEditing,
    required this.copyEmail,
    required this.copyPhone,
    required this.controller,
    required this.formatDob,
    this.displayName,
  });

  final Map<String, dynamic> userData;
  final bool isEditing;
  final VoidCallback copyEmail;
  final VoidCallback copyPhone;
  final ProfileBodyController controller;
  final String Function(String?) formatDob;
  final String? displayName;

  static const double _fieldGap = 14;

  InputDecoration _editDec(BuildContext context, String label,
      {String? suffix}) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      suffixText: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: GoogleFonts.poppins(
        fontSize: 13,
        color: HomeScreenTheme.mutedText(context),
      ),
      filled: true,
      fillColor: HomeScreenTheme.pageBackground(context),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: HomeScreenTheme.border(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primaryColor, width: 1.4),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: HomeScreenTheme.mutedText(context),
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _twoColumnGrid(BuildContext context, List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        const gap = 10.0;
        final tileW = (w - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: children
              .map((c) => SizedBox(width: tileW, child: c))
              .toList(),
        );
      },
    );
  }

  Widget _vitalsReadOnlyRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ProfileMetricTile(
              icon: Icons.analytics_outlined,
              label: 'BMI (auto)',
              value: controller.bmiDisplay,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ProfileMetricTile(
              icon: Icons.local_fire_department_outlined,
              label: 'BMR (auto)',
              value: controller.bmrDisplay,
            ),
          ),
        ],
      ),
    );
  }

  Widget _genderToggle(BuildContext context) {
    final isFemale = controller.gender.value == 'female';
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: HomeScreenTheme.pageBackground(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HomeScreenTheme.border(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _genderChip(context, 'Male', !isFemale, () {
              controller.gender.value = 'male';
              if (!controller.bodyShapeOptions
                  .contains(controller.bodyShape.value)) {
                controller.bodyShape.value = null;
              }
              controller.onMetricChanged();
            }),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _genderChip(context, 'Female', isFemale, () {
              controller.gender.value = 'female';
              if (!controller.bodyShapeOptions
                  .contains(controller.bodyShape.value)) {
                controller.bodyShape.value = null;
              }
              controller.onMetricChanged();
            }),
          ),
        ],
      ),
    );
  }

  Widget _genderChip(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryColor.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? AppColors.primaryColor
                  : Colors.transparent,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: selected
                    ? AppColors.primaryColor
                    : HomeScreenTheme.bodyText(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    controller.seedFromUser(userData);
    final email = userData['user_id']?.toString() ??
        userData['email']?.toString() ??
        Globals.sharedPreferences.getString('email');
    final name = displayName ?? resolveDisplayName(userData);

    return Obx(() {
      final _ = controller.revision.value;
      return Form(
        key: controller.formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (name.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: HomeScreenTheme.headingText(context),
                  ),
                ),
              ),
            if (isEditing) ...[
              _sectionTitle(context, 'Basic info'),
              TextFormField(
                controller: controller.usernameCtrl,
                decoration: _editDec(context, 'Display name'),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z ]')),
                ],
                validator: personNameValidator,
              ),
              const SizedBox(height: _fieldGap),
              TextFormField(
                controller: controller.phoneCtrl,
                decoration: _editDec(context, 'Phone'),
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: phoneValidator,
              ),
              const SizedBox(height: _fieldGap),
              ProfileDetailRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: email,
              ),
              const SizedBox(height: _fieldGap),
              _sectionTitle(context, 'Gender'),
              _genderToggle(context),
              const SizedBox(height: _fieldGap),
              TextFormField(
                controller: controller.dobCtrl,
                readOnly: true,
                decoration: _editDec(context, 'Date of birth'),
                onTap: () => controller.pickDob(context),
              ),
              const SizedBox(height: _fieldGap),
              _sectionTitle(context, 'Measurements'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: controller.heightCtrl,
                      decoration: _editDec(context, 'Height', suffix: 'cm'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => controller.onMetricChanged(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: controller.weightCtrl,
                      decoration: _editDec(context, 'Weight', suffix: 'kg'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => controller.onMetricChanged(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _vitalsReadOnlyRow(context),
              const SizedBox(height: _fieldGap),
              _sectionTitle(context, 'Body shape'),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 168,
                ),
                itemCount: controller.bodyShapes.length,
                itemBuilder: (context, index) {
                  final shape = controller.bodyShapes[index];
                  final selected =
                      controller.bodyShape.value == shape.name;
                  return ProfileBodyShapeTile(
                    shape: shape,
                    selected: selected,
                    onTap: () {
                      controller.bodyShape.value =
                          selected ? null : shape.name;
                      controller.onMetricChanged();
                    },
                  );
                },
              ),
            ] else ...[
              ProfileDetailRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: email,
                onCopy: copyEmail,
              ),
              _twoColumnGrid(context, [
                ProfileMetricTile(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: userData['phone_number']?.toString(),
                  onCopy: copyPhone,
                ),
                ProfileMetricTile(
                  icon: Icons.wc_rounded,
                  label: 'Gender',
                  value: controller.gender.value,
                ),
                ProfileMetricTile(
                  icon: Icons.calendar_month_rounded,
                  label: 'Birthday',
                  value: formatDob(userData['dob']?.toString()),
                ),
                ProfileMetricTile(
                  icon: Icons.straighten_rounded,
                  label: 'Height',
                  value: userData['height'] != null
                      ? '${userData['height']} cm'
                      : null,
                ),
                ProfileMetricTile(
                  icon: Icons.monitor_weight_outlined,
                  label: 'Weight',
                  value: userData['weight'] != null
                      ? '${userData['weight']} kg'
                      : null,
                ),
                ProfileMetricTile(
                  icon: Icons.analytics_outlined,
                  label: 'BMI',
                  value: controller.bmiDisplay != '—'
                      ? controller.bmiDisplay
                      : userData['BMI']?.toString(),
                ),
                ProfileMetricTile(
                  icon: Icons.local_fire_department_outlined,
                  label: 'BMR',
                  value: controller.bmrDisplay != '—'
                      ? controller.bmrDisplay
                      : userData['BMR'] != null
                          ? '${userData['BMR']} kcal'
                          : null,
                ),
                ProfileMetricTile(
                  icon: Icons.accessibility_new_rounded,
                  label: 'Body shape',
                  value: controller.bodyShape.value ??
                      userData['body_shape']?.toString(),
                ),
              ]),
            ],
          ],
        ),
      );
    });
  }
}

class ProfileBodyShapeTile extends StatelessWidget {
  const ProfileBodyShapeTile({
    super.key,
    required this.shape,
    required this.selected,
    required this.onTap,
  });

  final BodyShape shape;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: selected
              ? HomeScreenTheme.accentSurface(context)
              : HomeScreenTheme.cardSurface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.primaryColor
                : HomeScreenTheme.border(context),
            width: selected ? 2.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: HomeScreenTheme.cardShadow(context),
              blurRadius: selected ? 10 : 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        shape.image,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        alignment: Alignment.center,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.broken_image_outlined,
                          color: HomeScreenTheme.mutedText(context),
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 10),
                  child: Text(
                    shape.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      color: HomeScreenTheme.bodyText(context),
                    ),
                  ),
                ),
              ],
            ),
            if (selected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 14,
                    color: AppColors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}