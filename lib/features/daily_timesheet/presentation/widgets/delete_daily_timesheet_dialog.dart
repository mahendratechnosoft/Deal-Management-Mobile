import 'package:flutter/material.dart';
import 'package:xpertbiz/core/utils/responsive.dart';

Future<void> showDeleteDailyTimesheetDialog(
  BuildContext context, {
  required String dateLabel,
  required VoidCallback onConfirm,
}) {
  return showDialog(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Responsive.h(18)),
        ),
        elevation: 8,
        insetPadding: EdgeInsets.symmetric(horizontal: Responsive.h(24)),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            Responsive.h(20),
            Responsive.h(22),
            Responsive.h(20),
            Responsive.h(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: Responsive.h(58),
                height: Responsive.h(58),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFFEF2F2),
                ),
                child: Center(
                  child: Container(
                    width: Responsive.h(42),
                    height: Responsive.h(42),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFFEE2E2),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: const Color(0xFFDC2626),
                      size: Responsive.h(24),
                    ),
                  ),
                ),
              ),
              SizedBox(height: Responsive.h(16)),
              Text(
                'Delete Timesheet?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: Responsive.h(17),
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              SizedBox(height: Responsive.h(8)),
              Text(
                'Are you sure you want to delete this daily timesheet entry for $dateLabel? This action cannot be undone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: Responsive.h(12.5),
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              SizedBox(height: Responsive.h(22)),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: OutlinedButton.styleFrom(
                        padding:
                            EdgeInsets.symmetric(vertical: Responsive.h(12)),
                        side: const BorderSide(
                          color: Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Responsive.h(10)),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: Responsive.h(13),
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: Responsive.h(10)),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                        onConfirm();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding:
                            EdgeInsets.symmetric(vertical: Responsive.h(12)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Responsive.h(10)),
                        ),
                      ),
                      child: Text(
                        'Delete',
                        style: TextStyle(
                          fontSize: Responsive.h(13),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
