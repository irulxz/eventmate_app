import 'package:flutter/material.dart';

/// Komponen badge status yang dipakai ulang untuk status pendaftaran, kehadiran, dan kegiatan.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  /// Badge status pendaftaran (pending, approved, rejected, cancelled).
  factory StatusBadge.registration(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const StatusBadge(
          label: 'Disetujui',
          backgroundColor: Color(0xFFDCFCE7),
          textColor: Color(0xFF166534),
        );
      case 'rejected':
        return const StatusBadge(
          label: 'Ditolak',
          backgroundColor: Color(0xFFFEE2E2),
          textColor: Color(0xFF991B1B),
        );
      case 'cancelled':
        return const StatusBadge(
          label: 'Dibatalkan',
          backgroundColor: Color(0xFFF1F5F9),
          textColor: Color(0xFF475569),
        );
      case 'pending':
      default:
        return const StatusBadge(
          label: 'Menunggu Verifikasi',
          backgroundColor: Color(0xFFFEF3C7),
          textColor: Color(0xFF92400E),
        );
    }
  }

  /// Badge status kehadiran (belum_hadir, hadir, tidak_hadir).
  factory StatusBadge.attendance(String status) {
    switch (status.toLowerCase()) {
      case 'hadir':
        return const StatusBadge(
          label: 'Hadir',
          backgroundColor: Color(0xFFDCFCE7),
          textColor: Color(0xFF166534),
        );
      case 'tidak_hadir':
        return const StatusBadge(
          label: 'Tidak Hadir',
          backgroundColor: Color(0xFFFEE2E2),
          textColor: Color(0xFF991B1B),
        );
      case 'belum_hadir':
      default:
        return const StatusBadge(
          label: 'Belum Hadir',
          backgroundColor: Color(0xFFF1F5F9),
          textColor: Color(0xFF475569),
        );
    }
  }

  /// Badge status kegiatan (draft, open, closed, finished, cancelled).
  factory StatusBadge.event(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return const StatusBadge(
          label: 'Dibuka',
          backgroundColor: Color(0xFFDBEAFE),
          textColor: Color(0xFF1E40AF),
        );
      case 'closed':
        return const StatusBadge(
          label: 'Ditutup',
          backgroundColor: Color(0xFFFEF3C7),
          textColor: Color(0xFF92400E),
        );
      case 'finished':
        return const StatusBadge(
          label: 'Selesai',
          backgroundColor: Color(0xFFCCFBF1),
          textColor: Color(0xFF115E59),
        );
      case 'cancelled':
        return const StatusBadge(
          label: 'Dibatalkan',
          backgroundColor: Color(0xFFFEE2E2),
          textColor: Color(0xFF991B1B),
        );
      case 'draft':
      default:
        return const StatusBadge(
          label: 'Draf',
          backgroundColor: Color(0xFFF1F5F9),
          textColor: Color(0xFF475569),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
