import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/services/provider_reservations_service.dart';

import 'provider_services_screen.dart';

class ProviderReservationsScreen extends StatefulWidget {
  const ProviderReservationsScreen({super.key});

  @override
  State<ProviderReservationsScreen> createState() =>
      _ProviderReservationsScreenState();
}

class _ProviderReservationsScreenState
    extends State<ProviderReservationsScreen> {
  final ProviderReservationsService _service = ProviderReservationsService();

  List<Map<String, dynamic>> _reservations = [];

  bool _isLoading = true;
  String? _errorMessage;
  String? _updatingReservationId;

  @override
  void initState() {
    super.initState();
    _loadReservations();
  }

  Future<void> _loadReservations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final reservations = await _service.getReservations();

      if (!mounted) return;

      setState(() {
        _reservations = reservations;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmReservation(String id) async {
    await _updateReservation(
      id,
      () => _service.confirmReservation(id),
      'Reserva confirmada correctamente.',
    );
  }

  Future<void> _completeReservation(String id) async {
    await _updateReservation(
      id,
      () => _service.completeReservation(id),
      'Reserva marcada como completada.',
    );
  }

  Future<void> _updateReservation(
    String id,
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_updatingReservationId != null) return;

    setState(() {
      _updatingReservationId = id;
    });

    try {
      await action();
      await _loadReservations();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() {
          _updatingReservationId = null;
        });
      }
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'PENDING':
        return 'Pendiente';
      case 'CONFIRMED':
        return 'Confirmada';
      case 'CANCELLED':
        return 'Cancelada';
      case 'COMPLETED':
        return 'Completada';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'CONFIRMED':
        return AppColors.success;
      case 'CANCELLED':
        return AppColors.error;
      case 'COMPLETED':
        return AppColors.darkPurple;
      default:
        return AppColors.warning;
    }
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return 'Fecha no disponible';

    final localDate = date.toLocal();

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year} · '
        '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildReservationCard(Map<String, dynamic> reservation) {
    final id = reservation['id'].toString();
    final status = reservation['status']?.toString() ?? 'PENDING';

    final pet = reservation['pet'] as Map<String, dynamic>? ?? {};
    final user = reservation['user'] as Map<String, dynamic>? ?? {};
    final service = reservation['service'] as Map<String, dynamic>? ?? {};

    final clientName = [
      user['firstName'],
      user['lastName'],
    ].where((value) => value != null && value.toString().isNotEmpty).join(' ');

    final isUpdating = _updatingReservationId == id;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grayGreen),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  service['name']?.toString() ?? 'Servicio',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGreen,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _statusColor(status).withAlpha(35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel(status),
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _statusColor(status),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          _infoRow(
            Icons.person_outline,
            'Cliente',
            clientName.isEmpty ? 'No disponible' : clientName,
          ),

          _infoRow(
            Icons.pets,
            'Mascota',
            pet['name']?.toString() ?? 'No disponible',
          ),

          _infoRow(
            Icons.calendar_month_outlined,
            'Fecha',
            _formatDate(reservation['date']),
          ),

          if (reservation['price'] != null)
            _infoRow(
              Icons.payments_outlined,
              'Valor',
              '\$${reservation['price']}',
            ),

          if (reservation['notes'] != null &&
              reservation['notes'].toString().isNotEmpty)
            _infoRow(
              Icons.notes,
              'Observaciones',
              reservation['notes'].toString(),
            ),

          if (status == 'PENDING' || status == 'CONFIRMED') ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isUpdating
                    ? null
                    : () {
                        if (status == 'PENDING') {
                          _confirmReservation(id);
                        } else {
                          _completeReservation(id);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isUpdating
                    ? const SizedBox(
                        height: 19,
                        width: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        status == 'PENDING'
                            ? 'Confirmar reserva'
                            : 'Marcar como completada',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(width: 9),
          Text(
            '$label: ',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.darkGreen,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: AppColors.error),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadReservations,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_reservations.isEmpty) {
      return Center(
        child: Text(
          'Todavía no tienes solicitudes de reserva.',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReservations,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(18),
        itemCount: _reservations.length,
        itemBuilder: (context, index) {
          return _buildReservationCard(_reservations[index]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text(
          'VeteApp.',
          style: GoogleFonts.poppins(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: AppColors.darkGreen,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mis servicios',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProviderServicesScreen(),
                ),
              );
            },
            icon: const Icon(
              Icons.medical_services_outlined,
              color: AppColors.primary,
            ),
          ),
          IconButton(
            tooltip: 'Actualizar reservas',
            onPressed: _loadReservations,
            icon: const Icon(Icons.refresh, color: AppColors.primary),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Solicitudes recibidas',
                  style: GoogleFonts.poppins(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGreen,
                  ),
                ),
                Text(
                  'Gestiona las citas de tus clientes',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }
}
