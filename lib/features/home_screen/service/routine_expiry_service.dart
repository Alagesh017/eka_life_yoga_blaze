// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/core/config/globals.dart';
import '../../custom_routines/widgets/routine_expiry_dialog.dart';
import 'user_service.dart';

class RoutineExpiryService extends GetxService {
  static const String lastCheckedKey = 'routine_expiry_last_checked';
  static const String dismissedRoutineKey = 'routine_expiry_dismissed';

  /// Check if the selected routine has expired or is expiring soon
  /// Returns true if notification was shown
  static Future<bool> checkAndNotifyRoutineExpiry(
    BuildContext context, {
    VoidCallback? onExploreRoutines,
  }) async {
    
    try {
      // Debug: Check all routine-related keys
      final allKeys = Globals.sharedPreferences.getKeys();
      allKeys.where((k) => k.toLowerCase().contains('routine')).toList();
      

     
      // Get selected routine data
      final routineJson =
          Globals.sharedPreferences.getString('selectedRoutineJson');

      

      if (routineJson == null || routineJson.isEmpty) {
        // Try alternative keys
        final altJson =
            Globals.sharedPreferences.getString('selected_routine_json') ??
                Globals.sharedPreferences.getString('routine_json');

        if (altJson != null && altJson.isNotEmpty) {
          
          return _processRoutineJson(context, altJson, onExploreRoutines);
        }

        return false;
      }

      return _processRoutineJson(context, routineJson, onExploreRoutines);
    } catch (e) {
      debugPrint('RoutineExpiryService: Exception caught: $e');
      return false;
    }
  }

  static Future<bool> _processRoutineJson(
    BuildContext context,
    String routineJson,
    VoidCallback? onExploreRoutines,
  ) async {
    try {
      final routineData = jsonDecode(routineJson) as Map<String, dynamic>;
      debugPrint(
          '📋 RoutineExpiryService: Parsed routine data, keys: ${routineData.keys.join(", ")}');

      // Check if it's a custom routine (has end_date)
      final endDateStr = routineData['end_date'] ??
          routineData['endDate'] ??
          routineData['end_time'] ??
          routineData['expiry_date'];


      if (endDateStr == null) {
       
        return false; // Not a custom routine
      }

      final routineId = routineData['routine_yoga_id'] ??
          routineData['id'] ??
          routineData['routine_id'];


      // Parse end date
      final endDate = _parseDate(endDateStr);
      if (endDate == null) {
        return false;
      }

      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final endDateOnly = DateTime(endDate.year, endDate.month, endDate.day);

  

      final daysRemaining = endDateOnly.difference(todayDate).inDays;

      // For expired routines (0 or negative days), ALWAYS show dialog - no dismissal allowed
      if (daysRemaining <= 0) {
     

        if (!context.mounted) return false;

        await showExpiryDialog(
          context,
          routineName: routineData['routine_yoga_name'] ??
              routineData['name'] ??
              'Your Custom Routine',
          daysRemaining: daysRemaining,
          endDate: endDate,
          routineId: routineId,
          onExploreRoutines: onExploreRoutines,
          isExpired: true,
          allowExtend: routineData['program_days'] == null,
        );

        return true;
      }

      // For routines expiring soon (1-3 days), allow dismissal and daily checks
      if (daysRemaining <= 3) {
        // Check if already dismissed for this routine
        final dismissedRoutineId =
            Globals.sharedPreferences.getInt(dismissedRoutineKey);
        

        if (dismissedRoutineId == routineId) {
          // Check if dismiss was within last 24 hours
          final dismissTimeStr = Globals.sharedPreferences
              .getString('${dismissedRoutineKey}_time');
          if (dismissTimeStr != null) {
            final dismissTime = DateTime.tryParse(dismissTimeStr);
            if (dismissTime != null) {
              final hoursSinceDismiss =
                  DateTime.now().difference(dismissTime).inHours;
              
              if (hoursSinceDismiss < 24) {
             
                return false; // Still within 24-hour reminder period
              } else {
                // Clear old dismissal to show again
                await Globals.sharedPreferences.remove(dismissedRoutineKey);
                await Globals.sharedPreferences
                    .remove('${dismissedRoutineKey}_time');
              }
            }
          } else {
            // No timestamp, skip for this session
            return false;
          }
        }

        // Check last notification time (don't spam every app open)
        final lastChecked = Globals.sharedPreferences.getString(lastCheckedKey);

        if (lastChecked != null) {
          final lastCheckedDate = DateTime.tryParse(lastChecked);
          if (lastCheckedDate != null) {
            final daysSinceLastCheck =
                todayDate.difference(lastCheckedDate).inDays;
           
            if (daysSinceLastCheck < 1) {
              
              return false; // Already checked today
            }
          }
        }

        await Globals.sharedPreferences
            .setString(lastCheckedKey, todayDate.toIso8601String());

        if (!context.mounted) return false;

        await showExpiryDialog(
          context,
          routineName: routineData['routine_yoga_name'] ??
              routineData['name'] ??
              'Your Custom Routine',
          daysRemaining: daysRemaining,
          endDate: endDate,
          routineId: routineId,
          onExploreRoutines: onExploreRoutines,
          isExpired: false,
          allowExtend: routineData['program_days'] == null,
        );

        return true;
      }

   
      return false;
    } catch (e) {
      debugPrint('RoutineExpiryService: Exception caught: $e');
      return false;
    }
  }

  static DateTime? _parseDate(dynamic dateStr) {
    if (dateStr == null) return null;
    try {
      return DateTime.parse(dateStr.toString());
    } catch (e) {
      debugPrint('Error parsing date: $dateStr - $e');
      return null;
    }
  }

  /// Show the expiry dialog
  static Future<void> showExpiryDialog(
    BuildContext context, {
    required String routineName,
    required int daysRemaining,
    required DateTime endDate,
    required dynamic routineId,
    VoidCallback? onExploreRoutines,
    bool isExpired = false,
    bool allowExtend = true,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return RoutineExpiryDialog(
          routineName: routineName,
          daysRemaining: daysRemaining,
          endDate: endDate,
          routineId: routineId,
          onExploreRoutines: onExploreRoutines,
          isExpired: isExpired,
          allowExtend: allowExtend,
        );
      },
    );
  }

  /// Clear dismissal flag (useful when user selects a new routine)
  static Future<void> clearDismissal() async {
    await Globals.sharedPreferences.remove(dismissedRoutineKey);
    await Globals.sharedPreferences.remove('${dismissedRoutineKey}_time');
    await Globals.sharedPreferences.remove(lastCheckedKey);
  
  }

  /// Clear expired routine from SharedPreferences and backend database
  static Future<void> clearExpiredRoutine(dynamic routineId) async {
    try {
      // Clear routine data from SharedPreferences
      // NOTE: We keep 'day_list' and 'day_list_json' as they represent user's preferred workout days
      await Globals.sharedPreferences.remove('selected_routine');
      await Globals.sharedPreferences.remove('selected_routine_id');
      await Globals.sharedPreferences.remove('selectedRoutineId');
      await Globals.sharedPreferences.remove('selectedRoutineName');
      await Globals.sharedPreferences.remove('selectedRoutineJson');

     

      // Clear from backend database
      final userEmail = Globals.sharedPreferences.getString('email') ??
          Globals.sharedPreferences.getString('user_id');

      if (userEmail != null && userEmail.isNotEmpty) {
        try {
          final service = UserService();

          // Send routineId as 0 or null to clear the selection
          final ok = await service.updateSelectedRoutine(
            userId: userEmail,
            routineId: 0, // 0 indicates no routine selected
          );
          if (ok) {
            debugPrint(
                'RoutineExpiryService: Cleared expired routine from backend for user $userEmail');
          } else {
            debugPrint(
                'RoutineExpiryService: Failed to clear expired routine from backend for user $userEmail');
          }
       
        } catch (e) {
          debugPrint(
              'RoutineExpiryService: Error clearing routine from backend: $e');
        }
      } else {
        debugPrint(
            'RoutineExpiryService: No user email found, skipping backend clear');
      }
    } catch (e) {
      debugPrint('RoutineExpiryService: Error in clearExpiredRoutine: $e');
    }
  }

  /// Force check routine expiry (bypass time checks)
  static Future<bool> forceCheckRoutineExpiry(
    BuildContext context, {
    VoidCallback? onExploreRoutines,
  }) async {
    try {
      // Temporarily clear last checked to force notification
      final lastChecked = Globals.sharedPreferences.getString(lastCheckedKey);
      final dismissedId = Globals.sharedPreferences.getInt(dismissedRoutineKey);
      final dismissedTime =
          Globals.sharedPreferences.getString('${dismissedRoutineKey}_time');

      await Globals.sharedPreferences.remove(lastCheckedKey);
      await Globals.sharedPreferences.remove(dismissedRoutineKey);
      await Globals.sharedPreferences.remove('${dismissedRoutineKey}_time');

      final result = await checkAndNotifyRoutineExpiry(
        context,
        onExploreRoutines: onExploreRoutines,
      );

      // Restore if no notification was shown
      if (!result) {
        if (lastChecked != null) {
          await Globals.sharedPreferences
              .setString(lastCheckedKey, lastChecked);
        }
        if (dismissedId != null) {
          await Globals.sharedPreferences
              .setInt(dismissedRoutineKey, dismissedId);
        }
        if (dismissedTime != null) {
          await Globals.sharedPreferences
              .setString('${dismissedRoutineKey}_time', dismissedTime);
        }
      }

      return result;
    } catch (e) {
      debugPrint('Error in force check routine expiry: $e');
      return false;
    }
  }

  /// Test method: Create a test routine with expiry date for debugging
  static Future<void> setTestExpiringRoutine({int daysUntilExpiry = 2}) async {
    final endDate = DateTime.now().add(Duration(days: daysUntilExpiry));

    final testRoutine = {
      'id': 999,
      'routine_yoga_id': 999,
      'name': 'Test Expiring Routine',
      'routine_yoga_name': 'Test Expiring Routine',
      'activity_type': 'custom',
      'end_date': endDate.toIso8601String(),
      'difficulty': 'beginner',
      'routine_type': 'strength',
    };

    final jsonStr = jsonEncode(testRoutine);
    await Globals.sharedPreferences.setString('selectedRoutineJson', jsonStr);
    await Globals.sharedPreferences.setInt('selectedRoutineId', 999);
    await Globals.sharedPreferences
        .setString('selectedRoutineName', 'Test Expiring Routine');
  }
}
