import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

import '../../core/services/pets_service.dart';
import '../../core/services/providers_service.dart';
import '../../core/services/reservations_service.dart';

class ReservationScreen extends StatefulWidget {
  const ReservationScreen({super.key});

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  int _selectedIndex = 2;

  final PetsService _petsService = PetsService();
  final ProvidersService _providersService = ProvidersService();
  final ReservationsService _reservationsService = ReservationsService();

  String _selectedService = 'Veterinaria';
  String? _selectedPetId;
  String? _selectedProviderId;
  String? _selectedServiceId;

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  String _selectedTime = '3:00 p.m.';

  List<Map<String, dynamic>> _pets = [];
  List<Map<String, dynamic>> _providers = [];
  List<Map<String, dynamic>> _allServices = [];

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  final List<String> _services = [
    'Veterinaria',
    'Peluquería',
    'Paseos',
    'Guardería',
  ];

  final List<String> _times = [
    '8:00 a.m.',
    '9:00 a.m.',
    '10:00 a.m.',
    '2:00 p.m.',
    '3:00 p.m.',
    '4:00 p.m.',
  ];

  // Relación entre las categorías visuales y las categorías
  // que pueden estar registradas en el backend.
  final Map<String, List<String>> _categoryAliases = {
    'Veterinaria': ['consulta', 'veterinaria'],
    'Peluquería': ['peluquería', 'peluqueria', 'grooming'],
    'Paseos': ['paseos', 'paseo'],
    'Guardería': ['guardería', 'guarderia'],
  };

  String get _selectedPet {
    final matches = _pets.where(
      (pet) => pet['id'].toString() == _selectedPetId,
    );

    return matches.isEmpty
        ? 'Selecciona una mascota'
        : matches.first['name'].toString();
  }

  List<Map<String, dynamic>> get _servicesForCategory {
    final categories = _categoryAliases[_selectedService] ?? [];

    return _allServices.where((service) {
      final category = service['category'].toString().toLowerCase().trim();

      return categories.contains(category);
    }).toList();
  }

  List<Map<String, dynamic>> get _providersForCategory {
    final providerIds = _servicesForCategory
        .map((service) => service['providerId'].toString())
        .toSet();

    return _providers.where((provider) {
      return providerIds.contains(provider['id'].toString());
    }).toList();
  }

  List<Map<String, dynamic>> get _servicesForProvider {
    return _servicesForCategory.where((service) {
      return service['providerId'].toString() == _selectedProviderId;
    }).toList();
  }

  String get _serviceDescription {
    switch (_selectedService) {
      case 'Veterinaria':
        return 'La salud de tu mascota es nuestra prioridad ♥';
      case 'Peluquería':
        return 'Porque tu mascota también merece verse increíble ♥';
      case 'Paseos':
        return 'Nuevas aventuras para tu mejor amigo ♥';
      case 'Guardería':
        return 'Un lugar especial para cuidar de tu mascota ♥';
      default:
        return 'El bienestar de tu mascota es lo más importante ♥';
    }
  }

  IconData get _serviceIcon {
    switch (_selectedService) {
      case 'Veterinaria':
        return Icons.medical_services_outlined;
      case 'Peluquería':
        return Icons.content_cut;
      case 'Paseos':
        return Icons.directions_walk;
      case 'Guardería':
        return Icons.home_outlined;
      default:
        return Icons.pets;
    }
  }

  String _weekday(int weekday) {
    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return days[weekday - 1];
  }

  String _month(int month) {
    const months = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    return months[month - 1];
  }

  List<Map<String, dynamic>> _myReservations = [];

  @override
  void initState() {
    super.initState();
    _loadReservationData();
  }

  Widget _buildMyReservations() {
    if (_myReservations.isEmpty) {
      return Text(
        'Aún no tienes reservas registradas.',
        style: GoogleFonts.poppins(
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      );
    }

    return Column(
      children: _myReservations.map((reservation) {
        final pet = reservation['pet'];
        final provider = reservation['provider'];
        final service = reservation['service'];

        final date = DateTime.tryParse(reservation['date']?.toString() ?? '')
            ?.toLocal();

        final status = reservation['status']?.toString() ?? 'PENDING';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.grayGreen),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                service?['name']?.toString() ?? 'Servicio',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGreen,
                ),
              ),
              const SizedBox(height: 6),
              Text('Mascota: ${pet?['name'] ?? 'No disponible'}'),
              Text(
                'Proveedor: ${provider?['businessName'] ?? 'No disponible'}',
              ),
              if (date != null)
                Text(
                  'Fecha: ${date.day}/${date.month}/${date.year} '
                  '${date.hour.toString().padLeft(2, '0')}:'
                  '${date.minute.toString().padLeft(2, '0')}',
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _reservationStatus(status),
                  const Spacer(),
                  if (status == 'PENDING' || status == 'CONFIRMED')
                    TextButton(
                      onPressed: () =>
                          _cancelReservation(reservation['id'].toString()),
                      child: const Text('Cancelar'),
                    ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _cancelReservation(String reservationId) async {
    try {
      await _reservationsService.cancelReservation(reservationId);

      final reservations = await _reservationsService.getMyReservations();

      if (!mounted) return;

      setState(() {
        _myReservations = reservations;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reserva cancelada correctamente.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _reservationStatus(String status) {
    final label =
        {
          'PENDING': 'Pendiente',
          'CONFIRMED': 'Confirmada',
          'CANCELLED': 'Cancelada',
          'COMPLETED': 'Completada',
        }[status] ??
        status;

    return Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: status == 'CONFIRMED'
            ? AppColors.success
            : status == 'CANCELLED'
            ? AppColors.error
            : AppColors.darkGreen,
      ),
    );
  }

  Future<void> _loadReservationData() async {
    try {
      final pets = await _petsService.getPets();
      final providers = await _providersService.getProviders();

      final allServices = <Map<String, dynamic>>[];

      for (final provider in providers) {
        final providerId = provider['id'].toString();

        final services = await _providersService.getProviderServices(
          providerId,
        );

        for (final service in services) {
          allServices.add({
            ...service,
            'providerId': providerId,
            'providerName': provider['businessName'],
          });
        }
      }

      if (!mounted) return;
      final reservations = await _reservationsService.getMyReservations();
      setState(() {
        _pets = pets;
        _providers = providers;
        _allServices = allServices;
        _myReservations = reservations;
        _selectedPetId = pets.isNotEmpty ? pets.first['id'].toString() : null;

        _selectedProviderId = null;
        _selectedServiceId = null;

        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  String _formattedDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')} '
        '${_month(date.month)} ${date.year}';
  }

  Future<void> _confirmReservation() async {
    if (_isSaving) return;

    if (_selectedPetId == null ||
        _selectedProviderId == null ||
        _selectedServiceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona una mascota, un proveedor y un servicio.'),
        ),
      );
      return;
    }

    final reservationDate = _reservationDateTime();

    if (!reservationDate.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una fecha y hora futura.')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final result = await _reservationsService.createReservation(
        petId: _selectedPetId!,
        serviceId: _selectedServiceId!,
        date: reservationDate,
      );

      if (!mounted) return;

      final reservation = result['reservation'];

      setState(() {
        _isSaving = false;
      });

      await showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('¡Reserva creada!'),
          content: const Text(
            'Tu solicitud de reserva se guardó correctamente.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      final reservations = await _reservationsService.getMyReservations();

      if (!mounted) return;

      setState(() {
        _myReservations = reservations;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reserva registrada correctamente.')),
      );

      // Recarga los datos de la pantalla si es necesario.
      debugPrint('Reserva creada: ${reservation?['id']}');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _sectionTitle(String number, String title) {
    return Row(
      children: [
        Container(
          width: 21,
          height: 21,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.darkGreen,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.darkGreen,
          ),
        ),
      ],
    );
  }

  Widget _buildServiceSelector() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.softGreen,
        border: Border.all(color: AppColors.grayGreen),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.pets, color: AppColors.darkGreen, size: 27),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedService,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppColors.darkGreen,
                ),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGreen,
                ),
                items: _services.map((service) {
                  return DropdownMenuItem(value: service, child: Text(service));
                }).toList(),

                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedService = value;

                      final providers = _providersForCategory;

                      _selectedProviderId = providers.isNotEmpty
                          ? providers.first['id'].toString()
                          : null;

                      final services = _servicesForProvider;

                      _selectedServiceId = services.isNotEmpty
                          ? services.first['id'].toString()
                          : null;
                    });
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceInformation() {
    return Row(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: AppColors.grayGreen.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(_serviceIcon, size: 43, color: AppColors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _serviceDescription,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.star, size: 15, color: Color(0xFF8BAA55)),
                  const SizedBox(width: 6),
                  Text(
                    '4.8',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '(1.2k reseñas)',
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPetSelector() {
    if (_pets.isEmpty) {
      return const Text(
        'No tienes mascotas registradas. '
        'Registra una mascota para continuar.',
      );
    }

    return DropdownButtonFormField<String>(
      value: _selectedPetId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Selecciona tu mascota',
        border: OutlineInputBorder(),
      ),
      items: _pets.map((pet) {
        final type = _petTypeLabel(pet['type']?.toString() ?? '');
        final breed = pet['breed']?.toString();

        final details = [
          type,
          if (breed != null && breed.isNotEmpty) breed,
        ].join(' · ');

        return DropdownMenuItem<String>(
          value: pet['id'].toString(),
          child: Text('${pet['name']} — $details'),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedPetId = value;
        });
      },
    );
  }

  String _petTypeLabel(String type) {
    switch (type.toUpperCase()) {
      case 'DOG':
        return 'Perro';
      case 'CAT':
        return 'Gato';
      case 'BIRD':
        return 'Ave';
      case 'OTHER':
        return 'Otro';
      default:
        return 'Mascota';
    }
  }

  Widget _buildProviderSelector() {
    final providers = _providersForCategory;

    if (providers.isEmpty) {
      return const Text('No hay proveedores disponibles para esta categoría.');
    }

    return DropdownButtonFormField<String>(
      value: _selectedProviderId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Selecciona un proveedor',
        border: OutlineInputBorder(),
      ),
      items: providers.map((provider) {
        return DropdownMenuItem<String>(
          value: provider['id'].toString(),
          child: Text(provider['businessName'].toString()),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedProviderId = value;
          final services = _servicesForProvider;
          _selectedServiceId = services.isNotEmpty
              ? services.first['id'].toString()
              : null;
        });
      },
    );
  }

  Widget _buildRealServiceSelector() {
    final services = _servicesForProvider;

    if (_selectedProviderId == null) {
      return const Text('Primero selecciona un proveedor.');
    }

    if (services.isEmpty) {
      return const Text('Este proveedor no tiene servicios disponibles.');
    }

    return DropdownButtonFormField<String>(
      value: _selectedServiceId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Selecciona un servicio',
        border: OutlineInputBorder(),
      ),
      items: services.map((service) {
        return DropdownMenuItem<String>(
          value: service['id'].toString(),
          child: Text(service['name'].toString()),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedServiceId = value;
        });
      },
    );
  }

  Widget _buildDateSelector() {
    return Row(
      children: List.generate(5, (index) {
        final date = DateTime.now().add(Duration(days: index + 1));
        final isSelected =
            date.year == _selectedDate.year &&
            date.month == _selectedDate.month &&
            date.day == _selectedDate.day;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedDate = date;
              });
            },
            child: Container(
              height: 69,
              margin: EdgeInsets.only(right: index == 4 ? 0 : 7),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.white,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.grayGreen,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _weekday(date.weekday),
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: isSelected
                          ? Colors.white70
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    date.day.toString().padLeft(2, '0'),
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : AppColors.darkGreen,
                    ),
                  ),
                  Text(
                    _month(date.month),
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: isSelected
                          ? Colors.white70
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildTimeSelector() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _times.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 7,
        crossAxisSpacing: 8,
        childAspectRatio: 2.55,
      ),
      itemBuilder: (context, index) {
        final time = _times[index];
        final isSelected = time == _selectedTime;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedTime = time;
            });
          },
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.white,
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.grayGreen,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              time,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected ? Colors.white : AppColors.darkGreen,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildConfirmation() {
    final pet = _pets.firstWhere((item) => item['name'] == _selectedPet);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.softGreen,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Expanded(child: _summaryItem(Icons.pets, 'Mascota', _selectedPet)),
          Expanded(
            child: _summaryItem(
              Icons.calendar_today_outlined,
              'Fecha',
              _formattedDate(_selectedDate),
            ),
          ),
          Expanded(
            child: _summaryItem(Icons.access_time, 'Hora', _selectedTime),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGreen,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  DateTime _reservationDateTime() {
    final parts = _selectedTime.split(' ');
    final clock = parts[0].split(':');

    var hour = int.parse(clock[0]);
    final minute = int.parse(clock[1]);

    final isPm = parts[1] == 'p.m.';

    if (isPm && hour != 12) {
      hour += 12;
    } else if (!isPm && hour == 12) {
      hour = 0;
    }

    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      hour,
      minute,
    );
  }

  Widget _buildBottomNavigation() {
    final items = [
      {'icon': Icons.home_outlined, 'label': 'Inicio'},
      {'icon': Icons.search, 'label': 'Buscar'},
      {'icon': Icons.favorite_border, 'label': 'Mascotas'},
      {'icon': Icons.calendar_month_outlined, 'label': 'Solicitudes'},
      {'icon': Icons.people_outline, 'label': 'Proveedores'},
    ];

    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: (index) {
        if (index == 0) {
          Navigator.pop(context);
        } else if (index != 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Esta sección estará disponible próximamente.'),
            ),
          );
        }
      },
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.grayGreen,
      selectedFontSize: 9,
      unselectedFontSize: 9,
      items: items.map((item) {
        return BottomNavigationBarItem(
          icon: Icon(item['icon'] as IconData),
          label: item['label'] as String,
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.grayGreen)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.pets, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'VeteApp.',
                    style: GoogleFonts.poppins(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.notifications_none,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.logout, color: AppColors.primary),
                  ),
                ],
              ),
            ),

            // CONTENIDO
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      label: Text(
                        'Volver',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),

                    /*  _buildProviderSelector(),
                    const SizedBox(height: 16),
                    _buildRealServiceSelector(),
                    const SizedBox(height: 16), */
                    Text(
                      'Proveedor',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkGreen,
                      ),
                    ),

                    const SizedBox(height: 8),

                    _buildProviderSelector(),

                    const SizedBox(height: 12),

                    Text(
                      'Servicio disponible',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkGreen,
                      ),
                    ),

                    const SizedBox(height: 8),

                    _buildRealServiceSelector(),

                    const SizedBox(height: 16),

                    _buildServiceInformation(),

                    const SizedBox(height: 16),
                    const Divider(color: AppColors.grayGreen),
                    const SizedBox(height: 14),

                    Text(
                      'Crear reserva',
                      style: GoogleFonts.poppins(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    Text(
                      'Selecciona la información para agendar tu cita',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 18),

                    _sectionTitle('1', 'Selecciona tu mascota'),
                    const SizedBox(height: 10),
                    _buildPetSelector(),

                    const SizedBox(height: 17),

                    _sectionTitle('2', 'Elige la fecha'),
                    const SizedBox(height: 10),
                    _buildDateSelector(),

                    const SizedBox(height: 17),

                    _sectionTitle('3', 'Selecciona el horario'),
                    const SizedBox(height: 10),
                    _buildTimeSelector(),

                    const SizedBox(height: 17),

                    _sectionTitle('4', 'Confirma tu reserva'),
                    const SizedBox(height: 10),
                    _buildConfirmation(),

                    const SizedBox(height: 17),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _confirmReservation,
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Reservar cita',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    const Divider(color: AppColors.grayGreen),
                    const SizedBox(height: 16),

                    Text(
                      'Mis reservas',
                      style: GoogleFonts.poppins(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGreen,
                      ),
                    ),

                    const SizedBox(height: 12),

                    _buildMyReservations(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }
}
