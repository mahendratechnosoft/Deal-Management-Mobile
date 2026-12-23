import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xpertbiz/core/utils/responsive.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';

class DailyTimesheetDetailSheet extends StatelessWidget {
  final DailyTimesheetModel entry;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const DailyTimesheetDetailSheet({
    super.key,
    required this.entry,
    required this.canEdit,
    required this.canDelete,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate = _formatDate(entry.date);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: EdgeInsets.only(
              top: Responsive.h(10),
              bottom: Responsive.h(8),
            ),
            width: Responsive.h(38),
            height: Responsive.h(4),
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          // Header
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.h(18),
              vertical: Responsive.h(6),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Timesheet',
                        style: TextStyle(
                          fontSize: Responsive.h(17),
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: Responsive.h(2)),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: Responsive.h(12),
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Scrollable content
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.h(18),
                vertical: Responsive.h(14),
              ),
              children: [
                // Author card
                Container(
                  padding: EdgeInsets.all(Responsive.h(12)),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(Responsive.h(10)),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: Responsive.h(18),
                        backgroundColor: const Color(0xFF2563EB),
                        child: Text(
                          entry.authorName.isNotEmpty
                              ? entry.authorName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontSize: Responsive.h(14),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      SizedBox(width: Responsive.h(10)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.authorName,
                              style: TextStyle(
                                fontSize: Responsive.h(13.5),
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            if (entry.createdAt != null)
                              Text(
                                'Logged ${_formatDateTime(entry.createdAt!)}',
                                style: TextStyle(
                                  fontSize: Responsive.h(11),
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            if (entry.updatedAt != null &&
                                entry.updatedAt != entry.createdAt)
                              Text(
                                'Updated ${_formatDateTime(entry.updatedAt!)}',
                                style: TextStyle(
                                  fontSize: Responsive.h(10.5),
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: Responsive.h(12)),

                // Work description
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(Responsive.h(12)),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(Responsive.h(10)),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WORK DESCRIPTION',
                        style: TextStyle(
                          fontSize: Responsive.h(10.5),
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                          letterSpacing: 0.6,
                        ),
                      ),
                      SizedBox(height: Responsive.h(6)),
                      if (entry.description.trim().isEmpty)
                        Text(
                          'No description provided.',
                          style: TextStyle(
                            fontSize: Responsive.h(12.5),
                            color: const Color(0xFF94A3B8),
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      else
                        Html(
                          data: entry.description,
                          style: {
                            'body': Style(
                              margin: Margins.zero,
                              padding: HtmlPaddings.zero,
                              fontSize: FontSize(Responsive.h(13)),
                              color: const Color(0xFF1E293B),
                              lineHeight: const LineHeight(1.5),
                            ),
                            'p': Style(
                              margin: Margins.only(bottom: 6),
                            ),
                          },
                          onLinkTap: (url, _, __) {
                            if (url != null) _openExternalUrl(url);
                          },
                        ),
                    ],
                  ),
                ),

                // Attachments
                if (entry.attachments.isNotEmpty) ...[
                  SizedBox(height: Responsive.h(12)),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(Responsive.h(12)),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(Responsive.h(10)),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ATTACHMENTS (${entry.attachments.length})',
                          style: TextStyle(
                            fontSize: Responsive.h(10.5),
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF64748B),
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: Responsive.h(10)),
                        for (final url in entry.attachments) ...[
                          _buildAttachmentTile(context, url),
                          SizedBox(height: Responsive.h(8)),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Footer Actions
          if (canEdit || canDelete) ...[
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  Responsive.h(18),
                  Responsive.h(10),
                  Responsive.h(18),
                  Responsive.h(12),
                ),
                child: Row(
                  children: [
                    if (canDelete && onDelete != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            onDelete!();
                          },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: Responsive.h(17),
                          ),
                          label: Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: Responsive.h(13),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFDC2626),
                            side: const BorderSide(color: Color(0xFFFECACA)),
                            backgroundColor: const Color(0xFFFEF2F2),
                            padding: EdgeInsets.symmetric(
                              vertical: Responsive.h(11),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(Responsive.h(10)),
                            ),
                          ),
                        ),
                      ),
                    if (canEdit && canDelete) SizedBox(width: Responsive.h(10)),
                    if (canEdit && onEdit != null)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            onEdit!();
                          },
                          icon: Icon(
                            Icons.edit_outlined,
                            size: Responsive.h(17),
                          ),
                          label: Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: Responsive.h(13),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(
                              vertical: Responsive.h(11),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(Responsive.h(10)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttachmentTile(BuildContext context, String url) {
    final isImg = DailyTimesheetModel.isImageUrl(url);
    final fileName = DailyTimesheetModel.fileNameFromUrl(url);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Responsive.h(9)),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isImg)
            GestureDetector(
              onTap: () => _showFullScreenImage(context, url, fileName),
              child: Stack(
                children: [
                  Image.network(
                    url,
                    height: Responsive.h(150),
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        height: Responsive.h(150),
                        color: const Color(0xFFF1F5F9),
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                    errorBuilder: (_, __, ___) => Container(
                      height: Responsive.h(80),
                      color: const Color(0xFFF1F5F9),
                      child: Center(
                        child: Icon(
                          Icons.broken_image_rounded,
                          size: Responsive.h(26),
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: Responsive.h(8),
                    bottom: Responsive.h(8),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: Responsive.h(8),
                        vertical: Responsive.h(4),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(Responsive.h(6)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.zoom_in_rounded,
                            size: Responsive.h(13),
                            color: Colors.white,
                          ),
                          SizedBox(width: Responsive.h(3)),
                          Text(
                            'Tap to Zoom',
                            style: TextStyle(
                              fontSize: Responsive.h(10),
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.h(10),
              vertical: Responsive.h(8),
            ),
            child: Row(
              children: [
                Icon(
                  isImg ? Icons.image_rounded : Icons.insert_drive_file_rounded,
                  size: Responsive.h(16),
                  color: const Color(0xFF2563EB),
                ),
                SizedBox(width: Responsive.h(8)),
                Expanded(
                  child: Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: Responsive.h(11.5),
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
                SizedBox(width: Responsive.h(6)),
                InkWell(
                  onTap: () => isImg
                      ? _showFullScreenImage(context, url, fileName)
                      : _openExternalUrl(url),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.h(8),
                      vertical: Responsive.h(3.5),
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(Responsive.h(5)),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: Text(
                      isImg ? 'View' : 'Open',
                      style: TextStyle(
                        fontSize: Responsive.h(10.5),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String url, String title) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(Responsive.h(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: Responsive.h(13),
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Responsive.h(8)),
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(url, fit: BoxFit.contain),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return DateFormat('EEEE, dd MMM yyyy').format(dt);
    } catch (_) {
      return raw;
    }
  }

  String _formatDateTime(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return raw;
    }
  }
}
