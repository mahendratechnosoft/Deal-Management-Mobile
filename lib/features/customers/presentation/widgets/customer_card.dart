import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/customers/data/model/customer_list_model.dart';

class CustomerCard extends StatelessWidget {
  final Customer customer;
  final VoidCallback onEdit;
  final VoidCallback? onTap;

  const CustomerCard({
    super.key,
    required this.customer,
    required this.onEdit,
    this.onTap,
  });

  static const List<Color> _avatarColors = [
    Color(0xFF2563EB), // Blue
    Color(0xFF4F46E5), // Indigo
    Color(0xFF7C3AED), // Violet
    Color(0xFF0D9488), // Teal
    Color(0xFF059669), // Emerald
    Color(0xFFD97706), // Amber
    Color(0xFFE11D48), // Rose
  ];

  Color _getAvatarColor(String name) {
    if (name.isEmpty) return _avatarColors.first;
    final int hash = name.codeUnits.fold(0, (prev, elem) => prev + elem);
    return _avatarColors[hash % _avatarColors.length];
  }

  String _getInitials(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return 'C';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'\s+'), '');
    if (cleanNumber.isEmpty) return;
    final Uri uri = Uri(scheme: 'tel', path: cleanNumber);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri);
      }
    } catch (_) {
      try {
        await launchUrl(uri);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open dialer for $phoneNumber')),
          );
        }
      }
    }
  }

  Future<void> _sendEmail(BuildContext context, String email) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) return;
    final Uri uri = Uri(
      scheme: 'mailto',
      path: cleanEmail,
    );
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri);
      }
    } catch (_) {
      try {
        await launchUrl(uri);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open email app for $cleanEmail')),
          );
        }
      }
    }
  }

  Future<void> _openWebsite(BuildContext context, String website) async {
    String url = website.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    final Uri uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open $website')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final LoginResponse? user = AuthLocalStorage.getUser();
    final bool canEditCustomer = user?.moduleAccess.customerEdit ?? true;

    final avatarColor = _getAvatarColor(customer.companyName);
    final String location = [
      if (customer.billingCity != null && customer.billingCity!.trim().isNotEmpty)
        customer.billingCity!.trim(),
      if (customer.billingCountry != null && customer.billingCountry!.trim().isNotEmpty)
        customer.billingCountry!.trim(),
    ].join(', ');

    final primaryPhone = customer.mobile.trim().isNotEmpty
        ? customer.mobile.trim()
        : customer.phone.trim();

    final revenueClean = customer.revenue?.replaceAll(RegExp(r'[^0-9.]'), '') ?? '';
    final revenueNum = double.tryParse(revenueClean);
    final bool showRevenue = revenueNum != null && revenueNum > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap ?? onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top Header: Avatar + Title + Status Pill ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: avatarColor.withValues(alpha: 0.12),
                      child: Text(
                        _getInitials(customer.companyName),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: avatarColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer.companyName.isEmpty
                                ? 'Unnamed Customer'
                                : customer.companyName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.2,
                              height: 1.2,
                            ),
                          ),
                          if (customer.industry.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.business_center_rounded,
                                  size: 12,
                                  color: Color(0xFF64748B),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    customer.industry.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusPill(status: customer.status),
                  ],
                ),

                const SizedBox(height: 8),

                // ── Detail Badges Row ──
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (location.isNotEmpty)
                      _InfoChip(
                        icon: Icons.location_on_outlined,
                        label: location,
                        color: const Color(0xFF475569),
                        bgColor: const Color(0xFFF1F5F9),
                      ),
                    // Amount/Revenue ONLY if greater than 0
                    if (showRevenue)
                      _InfoChip(
                        icon: Icons.currency_rupee,
                        label: customer.revenue!.trim(),
                        color: const Color(0xFF059669),
                        bgColor: const Color(0xFFECFDF5),
                      ),
                    if (customer.website != null && customer.website!.trim().isNotEmpty)
                      InkWell(
                        onTap: () => _openWebsite(context, customer.website!),
                        borderRadius: BorderRadius.circular(6),
                        child: _InfoChip(
                          icon: Icons.link_rounded,
                          label: customer.website!.trim(),
                          color: const Color(0xFF2563EB),
                          bgColor: const Color(0xFFEFF6FF),
                        ),
                      ),
                    if (customer.gstin != null && customer.gstin!.trim().isNotEmpty)
                      _InfoChip(
                        icon: Icons.receipt_long_outlined,
                        label: 'GST: ${customer.gstin!.trim()}',
                        color: const Color(0xFF6366F1),
                        bgColor: const Color(0xFFEEF2FF),
                      ),
                  ],
                ),

                // ── Contact Numbers / Email (Display text only, no tap actions) ──
                if (primaryPhone.isNotEmpty || (customer.email != null && customer.email!.trim().isNotEmpty)) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      if (primaryPhone.isNotEmpty)
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.phone_rounded,
                                size: 12.5,
                                color: Color(0xFF059669),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  primaryPhone,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (customer.email != null && customer.email!.trim().isNotEmpty)
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.mail_outline_rounded,
                                size: 12.5,
                                color: Color(0xFF2563EB),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  customer.email!.trim(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],

                // ── Description (if available) ──
                if (customer.description != null && customer.description!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFF1F5F9)),
                    ),
                    child: Text(
                      customer.description!.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                        height: 1.25,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 4),

                // ── Bottom Action Row (Call, Email, and Edit buttons) ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Call Quick Button
                    if (primaryPhone.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(6),
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.phone_in_talk_rounded, size: 17),
                        color: const Color(0xFF059669),
                        tooltip: 'Call $primaryPhone',
                        onPressed: () => _makePhoneCall(context, primaryPhone),
                      ),

                    if (primaryPhone.isNotEmpty && customer.email != null && customer.email!.trim().isNotEmpty)
                      const SizedBox(width: 6),

                    // Mail Quick Button
                    if (customer.email != null && customer.email!.trim().isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(6),
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.email_outlined, size: 17),
                        color: const Color(0xFF2563EB),
                        tooltip: 'Email ${customer.email!.trim()}',
                        onPressed: () => _sendEmail(context, customer.email!.trim()),
                      ),

                    if (canEditCustomer) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.all(6),
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        color: const Color(0xFF475569),
                        tooltip: 'Edit Customer',
                        onPressed: onEdit,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final isTrue = status == true;
    final color = isTrue ? const Color(0xFF059669) : const Color(0xFF64748B);
    final bgColor = isTrue ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9);
    final label = isTrue ? 'Active' : 'Inactive';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 3.5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: color),
          const SizedBox(width: 3.5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
