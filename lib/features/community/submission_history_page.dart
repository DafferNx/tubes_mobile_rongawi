import 'package:material_ui/material_ui.dart';

import '../../core/widgets/app_image.dart';
import '../../services/app_storage_service.dart';
import '../profile/edit_profile_page.dart';

/// Halaman terpisah untuk melihat riwayat pengajuan tempat makan lengkap
/// (sesuai saran asdos pada menit 07:13–07:35).
class SubmissionHistoryPage extends StatefulWidget {
  const SubmissionHistoryPage({super.key});

  @override
  State<SubmissionHistoryPage> createState() => _SubmissionHistoryPageState();
}

class _SubmissionHistoryPageState extends State<SubmissionHistoryPage> {
  String _selectedStatus = 'all'; // 'all' | 'pending' | 'approved' | 'rejected'

  bool get _isDark => UserProfileData.isDarkMode;
  String _tr(String id, String en, [String? su]) =>
      UserProfileData.tr(id, en, su);

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '-';
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}';
  }

  ({String label, Color color, Color bg, IconData icon}) _statusMeta(
    String status,
  ) {
    switch (status) {
      case 'approved':
        return (
          label: _tr('Disetujui', 'Approved', 'Disatujuan'),
          color: Colors.green.shade700,
          bg: _isDark
              ? Colors.green.withValues(alpha: 0.18)
              : Colors.green.shade50,
          icon: Icons.check_circle_outline,
        );
      case 'rejected':
        return (
          label: _tr('Ditolak', 'Rejected', 'Ditolak'),
          color: Colors.red.shade600,
          bg: _isDark ? Colors.red.withValues(alpha: 0.18) : Colors.red.shade50,
          icon: Icons.cancel_outlined,
        );
      default:
        return (
          label: _tr('Menunggu', 'Pending', 'Ngantosan'),
          color: Colors.orange.shade800,
          bg: _isDark
              ? Colors.orange.withValues(alpha: 0.18)
              : Colors.orange.shade50,
          icon: Icons.schedule,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFB);
    final cardColor = _isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = _isDark ? Colors.white : Colors.black87;
    final borderColor = _isDark ? Colors.grey.shade800 : Colors.grey.shade200;

    final filters = [
      ('all', _tr('Semua', 'All', 'Sadaya')),
      ('pending', _tr('Menunggu', 'Pending', 'Ngantosan')),
      ('approved', _tr('Disetujui', 'Approved', 'Disatujuan')),
      ('rejected', _tr('Ditolak', 'Rejected', 'Ditolak')),
    ];

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        foregroundColor: textColor,
        title: Text(
          _tr('Riwayat Pengajuan', 'Submission History', 'Riwayat Pangajuan'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<PlaceSubmission>>(
        valueListenable: AppStorageService.instance.submissionsNotifier,
        builder: (context, _, _) {
          final allSubmissions = AppStorageService.instance.mySubmissions;
          final filtered = _selectedStatus == 'all'
              ? allSubmissions
              : allSubmissions
                    .where((s) => s.status == _selectedStatus)
                    .toList();

          return Column(
            children: [
              // Filter Chips
              Container(
                width: double.infinity,
                color: cardColor,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.map((item) {
                      final key = item.$1;
                      final label = item.$2;
                      final count = key == 'all'
                          ? allSubmissions.length
                          : allSubmissions.where((s) => s.status == key).length;
                      final selected = _selectedStatus == key;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            '$label ($count)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: selected ? Colors.white : textColor,
                            ),
                          ),
                          selected: selected,
                          selectedColor: Colors.orange,
                          backgroundColor: _isDark
                              ? const Color(0xFF2A2A2A)
                              : Colors.grey.shade100,
                          side: BorderSide(
                            color: selected ? Colors.orange : borderColor,
                          ),
                          showCheckmark: false,
                          onSelected: (_) =>
                              setState(() => _selectedStatus = key),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: _isDark
                                      ? Colors.orange.withValues(alpha: 0.15)
                                      : Colors.orange.shade50,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.inbox_outlined,
                                  size: 40,
                                  color: Colors.orange,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _tr(
                                  'Belum ada riwayat pengajuan',
                                  'No submission history yet',
                                  'Teu acan aya riwayat pangajuan',
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _tr(
                                  'Pengajuan tempat makan dengan filter ini akan muncul di sini.',
                                  'Place submissions matching this filter will appear here.',
                                  'Pangajuan tempat tuang bakal muncul di dieu.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final sub = filtered[index];
                          final meta = _statusMeta(sub.status);
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: borderColor),
                              boxShadow: [
                                BoxShadow(
                                  color: _isDark
                                      ? Colors.black.withValues(alpha: 0.3)
                                      : Colors.grey.shade200,
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: AppImage(
                                        path: sub.imagePath,
                                        width: 68,
                                        height: 68,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            sub.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${sub.category} • ${sub.location}',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${sub.priceRange} • ${_formatDate(sub.createdAtIso)}',
                                            style: TextStyle(
                                              color: Colors.orange.shade700,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        sub.address,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: meta.bg,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            meta.icon,
                                            size: 14,
                                            color: meta.color,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            meta.label,
                                            style: TextStyle(
                                              color: meta.color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (sub.status == 'rejected' &&
                                    (sub.rejectionReason?.isNotEmpty ??
                                        false)) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: _isDark
                                          ? Colors.red.withValues(alpha: 0.14)
                                          : Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${_tr('Alasan penolakan', 'Rejection reason', 'Alesan panolakan')}: ${sub.rejectionReason}',
                                      style: TextStyle(
                                        color: Colors.red.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
