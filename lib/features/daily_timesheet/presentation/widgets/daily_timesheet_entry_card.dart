import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/core/utils/responsive.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';

class DailyTimesheetEntryCard extends StatelessWidget {
  final DailyTimesheetModel entry;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const DailyTimesheetEntryCard({
    super.key,
    required this.entry,
    required this.canEdit,
    required this.canDelete,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final previewText = entry.plainDescription;
    final timeLabel = _formatTime(entry.updatedAt ?? entry.createdAt);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(Responsive.h(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Responsive.h(12)),
        child: Container(
          padding: EdgeInsets.all(Responsive.h(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Responsive.h(12)),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author + Time + Actions row
              Row(
                children: [
                  CircleAvatar(
                    radius: Responsive.h(12),
                    backgroundColor: const Color(0xFFDBEAFE),
                    child: Text(
                      entry.authorName.isNotEmpty
                          ? entry.authorName[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        fontSize: Responsive.h(11),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                  SizedBox(width: Responsive.h(8)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: Responsive.h(12.5),
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        if (timeLabel != null)
                          Text(
                            timeLabel,
                            style: TextStyle(
                              fontSize: Responsive.h(10),
                              color: const Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (canEdit && onEdit != null)
                    _buildActionIcon(
                      icon: Icons.edit_outlined,
                      color: const Color(0xFF2563EB),
                      bgColor: const Color(0xFFEFF6FF),
                      tooltip: 'Edit',
                      onTap: onEdit!,
                    ),
                  if (canEdit && canDelete) SizedBox(width: Responsive.h(6)),
                  if (canDelete && onDelete != null)
                    _buildActionIcon(
                      icon: Icons.delete_outline_rounded,
                      color: const Color(0xFFDC2626),
                      bgColor: const Color(0xFFFEF2F2),
                      tooltip: 'Delete',
                      onTap: onDelete!,
                    ),
                ],
              ),

              // Description preview
              SizedBox(height: Responsive.h(8)),
              Text(
                previewText.isEmpty ? 'No description provided.' : previewText,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: Responsive.h(12),
                  color: previewText.isEmpty
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF334155),
                  fontStyle: previewText.isEmpty
                      ? FontStyle.italic
                      : FontStyle.normal,
                  height: 1.4,
                ),
              ),

              // Attachments summary strip
              if (entry.attachments.isNotEmpty) ...[
                SizedBox(height: Responsive.h(8)),
                _buildAttachmentStrip(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionIcon({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Responsive.h(7)),
        child: Container(
          padding: EdgeInsets.all(Responsive.h(5.5)),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(Responsive.h(7)),
          ),
          child: Icon(icon, size: Responsive.h(15), color: color),
        ),
      ),
    );
  }

  Widget _buildAttachmentStrip() {
    final images = entry.attachments
        .where(DailyTimesheetModel.isImageUrl)
        .toList();
    final total = entry.attachments.length;

    return Row(
      children: [
        if (images.isNotEmpty) ...[
          for (var i = 0; i < (images.length > 3 ? 3 : images.length); i++)
            Padding(
              padding: EdgeInsets.only(right: Responsive.h(5)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Responsive.h(5)),
                child: Image.network(
                  images[i],
                  width: Responsive.h(28),
                  height: Responsive.h(28),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: Responsive.h(28),
                    height: Responsive.h(28),
                    color: const Color(0xFFE2E8F0),
                    child: Icon(
                      Icons.image_outlined,
                      size: Responsive.h(14),
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ),
        ],
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: Responsive.h(7),
            vertical: Responsive.h(3),
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(Responsive.h(6)),
            border: Border.all(color: const Color(0xFFBFDBFE), width: 0.7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.attach_file_rounded,
                size: Responsive.h(12),
                color: const Color(0xFF1D4ED8),
              ),
              SizedBox(width: Responsive.h(3)),
              Text(
                total == 1 ? '1 attachment' : '$total attachments',
                style: TextStyle(
                  fontSize: Responsive.h(10.5),
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1D4ED8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String? _formatTime(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      return null;
    }
  }
}
