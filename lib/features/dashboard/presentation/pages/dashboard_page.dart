import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../equipos/presentation/bloc/equipos_bloc.dart';
import '../../../mantenimientos/presentation/bloc/mantenimientos_bloc.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../shared/presentation/widgets/stat_card.dart';
import '../../../../shared/presentation/widgets/loading_widget.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  void _loadDashboardData() {
    context.read<EquiposBloc>().add(const EquiposLoadRequested());
    context.read<MantenimientosBloc>().add(const MantenimientosLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDashboardData,
          ),
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: _showNotifications,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadDashboardData();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(),
              const SizedBox(height: 20),
              _buildStatisticsSection(),
              const SizedBox(height: 20),
              _buildChartsSection(),
              const SizedBox(height: 20),
              _buildQuickActionsSection(),
              const SizedBox(height: 20),
              _buildRecentActivitySection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is! AuthAuthenticated) {
          return const SizedBox.shrink();
        }

        final user = state.user;
        final greeting = _getGreeting();

        return Card(
          elevation: 4,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).primaryColor,
                  Theme.of(context).primaryColor.withOpacity(0.8),
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$greeting, ${user.nombre}!',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bienvenido al sistema de mantenimiento de equipos',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        color: Colors.white.withOpacity(0.8),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Último acceso: ${_formatLastAccess()}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatisticsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Resumen General',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        BlocBuilder<EquiposBloc, EquiposState>(
          builder: (context, equiposState) {
            return BlocBuilder<MantenimientosBloc, MantenimientosState>(
              builder: (context, mantenimientosState) {
                if (equiposState is EquiposLoading ||
                    mantenimientosState is MantenimientosLoading) {
                  return const LoadingWidget();
                }

                final equipos = equiposState is EquiposLoaded
                    ? equiposState.equipos
                    : <dynamic>[];
                final mantenimientos =
                    mantenimientosState is MantenimientosLoaded
                    ? mantenimientosState.mantenimientos
                    : <dynamic>[];

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.5,
                  children: [
                    StatCard(
                      title: 'Total Equipos',
                      value: equipos.length.toString(),
                      icon: Icons.precision_manufacturing,
                      color: Colors.blue,
                      onTap: () => context.go('/equipos'),
                    ),
                    StatCard(
                      title: 'Mantenimientos Pendientes',
                      value: mantenimientos
                          .where((m) => m.estadoMant == 1)
                          .length
                          .toString(),
                      icon: Icons.pending_actions,
                      color: Colors.orange,
                      onTap: () => context.go('/mantenimientos'),
                    ),
                    StatCard(
                      title: 'En Mantenimiento',
                      value: equipos
                          .where((e) => e.estado == 2)
                          .length
                          .toString(),
                      icon: Icons.build,
                      color: Colors.red,
                      onTap: () => context.go('/equipos'),
                    ),
                    StatCard(
                      title: 'Operativos',
                      value: equipos
                          .where((e) => e.estado == 1)
                          .length
                          .toString(),
                      icon: Icons.check_circle,
                      color: Colors.green,
                      onTap: () => context.go('/equipos'),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildChartsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Análisis Visual',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: BlocBuilder<EquiposBloc, EquiposState>(
            builder: (context, state) {
              if (state is! EquiposLoaded) {
                return const LoadingWidget();
              }

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estado de Equipos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: PieChart(
                          PieChartData(
                            sections: _buildPieChartSections(state.equipos),
                            centerSpaceRadius: 40,
                            sectionsSpace: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Acciones Rápidas',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2,
          children: [
            _buildQuickActionCard(
              'Nuevo Equipo',
              Icons.add_circle,
              Colors.blue,
              () => context.go('/equipos/nuevo'),
            ),
            _buildQuickActionCard(
              'Programar Mantenimiento',
              Icons.schedule,
              Colors.green,
              () => context.go('/mantenimientos/nuevo'),
            ),
            _buildQuickActionCard(
              'Ver Reportes',
              Icons.analytics,
              Colors.purple,
              () => context.go('/reportes'),
            ),
            _buildQuickActionCard(
              'Gestionar Personal',
              Icons.people,
              Colors.orange,
              () => context.go('/personal'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Actividad Reciente',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            TextButton(
              onPressed: () => context.go('/mantenimientos'),
              child: const Text('Ver Todo'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        BlocBuilder<MantenimientosBloc, MantenimientosState>(
          builder: (context, state) {
            if (state is MantenimientosLoading) {
              return const LoadingWidget();
            }

            if (state is! MantenimientosLoaded ||
                state.mantenimientos.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.history, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No hay actividad reciente',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                ),
              );
            }

            final recentMantenimientos = state.mantenimientos.take(5).toList();

            return Card(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recentMantenimientos.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final mantenimiento = recentMantenimientos[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _getStatusColor(
                        mantenimiento.estadoMant,
                      ),
                      child: Icon(
                        _getStatusIcon(mantenimiento.estadoMant),
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Equipo: ${mantenimiento.idEquipo}', // TODO: Obtener código del equipo
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${_getTipoMantenimiento(mantenimiento.tipoMantenimiento)} - ${_getEstadoMantenimiento(mantenimiento.estadoMant)}',
                    ),
                    trailing: Text(
                      _formatDate(mantenimiento.fechaIngreso),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    onTap: () =>
                        context.go('/mantenimientos/${mantenimiento.id}'),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  List<PieChartSectionData> _buildPieChartSections(List<dynamic> equipos) {
    final operativos = equipos.where((e) => e.estado == 1).length;
    final enMantenimiento = equipos.where((e) => e.estado == 2).length;
    final fueraServicio = equipos.where((e) => e.estado == 0).length;
    final total = equipos.length;

    if (total == 0) return [];

    return [
      PieChartSectionData(
        color: Colors.green,
        value: operativos.toDouble(),
        title: '${(operativos / total * 100).toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      PieChartSectionData(
        color: Colors.orange,
        value: enMantenimiento.toDouble(),
        title: '${(enMantenimiento / total * 100).toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      PieChartSectionData(
        color: Colors.red,
        value: fueraServicio.toDouble(),
        title: '${(fueraServicio / total * 100).toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ];
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 18) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _formatLastAccess() {
    // TODO: Implementar formato de último acceso desde SharedPreferences
    return 'Hace 2 horas';
  }

  Color _getStatusColor(int estado) {
    switch (estado) {
      case 1:
        return Colors.orange; // En espera
      case 2:
        return Colors.blue; // Programado
      case 3:
        return Colors.green; // Finalizado
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(int estado) {
    switch (estado) {
      case 1:
        return Icons.pending;
      case 2:
        return Icons.schedule;
      case 3:
        return Icons.check_circle;
      default:
        return Icons.help;
    }
  }

  String _getTipoMantenimiento(int tipo) {
    switch (tipo) {
      case 1:
        return 'Preventivo';
      case 2:
        return 'Programado';
      case 3:
        return 'De reparación';
      default:
        return 'Desconocido';
    }
  }

  String _getEstadoMantenimiento(int estado) {
    switch (estado) {
      case 1:
        return 'En espera';
      case 2:
        return 'Programado';
      case 3:
        return 'Finalizado';
      default:
        return 'Desconocido';
    }
  }

  String _formatDate(DateTime? fecha) {
    if (fecha == null) return 'Sin fecha';

    final now = DateTime.now();
    final difference = now.difference(fecha);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return 'Hace ${difference.inMinutes} min';
      }
      return 'Hace ${difference.inHours}h';
    } else if (difference.inDays < 7) {
      return 'Hace ${difference.inDays}d';
    }

    return '${fecha.day}/${fecha.month}/${fecha.year}';
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            color: Colors.white,
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.notifications),
                    const SizedBox(width: 8),
                    Text(
                      'Notificaciones',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: const [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange,
                        child: Icon(Icons.warning, color: Colors.white),
                      ),
                      title: Text('Mantenimiento Vencido'),
                      subtitle: Text(
                        'El equipo AC001 tiene un mantenimiento vencido desde hace 2 días',
                      ),
                      trailing: Text('2d'),
                    ),
                    Divider(),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue,
                        child: Icon(Icons.schedule, color: Colors.white),
                      ),
                      title: Text('Mantenimiento Programado'),
                      subtitle: Text(
                        'Recordatorio: Mantenimiento del equipo PC008 programado para mañana',
                      ),
                      trailing: Text('1d'),
                    ),
                    Divider(),
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green,
                        child: Icon(Icons.check, color: Colors.white),
                      ),
                      title: Text('Mantenimiento Completado'),
                      subtitle: Text(
                        'Se completó el mantenimiento del equipo RE015',
                      ),
                      trailing: Text('3h'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
