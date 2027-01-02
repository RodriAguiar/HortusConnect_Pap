import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'pages/sensores_page.dart';
import 'pages/automacao_page.dart';
import 'pages/historico_page.dart';
import 'pages/perfil_page.dart';
import 'servico_api.dart';

void main() {
  runApp(const EstufaApp());
}

class EstufaApp extends StatelessWidget {
  const EstufaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Estufa Central',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F6F3),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3E9C62),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      home: const PainelEstufaPage(),
    );
  }
}

class PainelEstufaPage extends StatefulWidget {
  const PainelEstufaPage({super.key});

  @override
  State<PainelEstufaPage> createState() => _PainelEstufaPageState();
}

class _PainelEstufaPageState extends State<PainelEstufaPage> {
  // Estados simulados (prontos para ligar ao teu backend Node-RED / MQTT)
  bool irrigacaoAtiva = false;
  bool ventilacaoAtiva = false;
  int abaSelecionada = 0;

  // Dados dos sensores reais
  double tempInterna = 0;
  int humidadeRelativa = 0;
  int humidadeSolo = 0;
  double tempExterna = 0;

  // Limite máximo de eventos guardados em memória
  static const int _maxEventosHistorico = 35;

  // Lista dinâmica de eventos partilhada com o separador Histórico
  final List<EventoLog> eventos = [
    const EventoLog(
      hora: '19:30',
      data: 'Hoje',
      titulo: 'Irrigação automática concluída',
      detalhe: 'Duração: 4 min • Solo: 34% → 52%',
      icon: Icons.opacity_rounded,
      cor: Color(0xFF4A90E2),
      bg: Color(0xFFEAF2FC),
    ),
    const EventoLog(
      hora: '14:15',
      data: 'Hoje',
      titulo: 'Ventilação ativada',
      detalhe: 'Motivo: Temp. interna > 28°C',
      icon: Icons.air_rounded,
      cor: Color(0xFF3E9C62),
      bg: Color(0xFFE7F4EB),
    ),
  ];

  void _registarEvento({
    required String titulo,
    required String detalhe,
    required IconData icon,
    required Color cor,
    required Color bg,
  }) {
    final agora = TimeOfDay.now();
    final horaFormatada =
        '${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}';

    setState(() {
      eventos.insert(
        0,
        EventoLog(
          hora: horaFormatada,
          data: 'Hoje',
          titulo: titulo,
          detalhe: detalhe,
          icon: icon,
          cor: cor,
          bg: bg,
        ),
      );

      // Mantém apenas os últimos 50 registos (remove o mais antigo)
      if (eventos.length > _maxEventosHistorico) {
        eventos.removeLast();
      }
    });
  }

  @override
  void initState() {
    super.initState();
    ServicoApi.instancia.addListener(_aoAtualizar);
    ServicoApi.instancia.iniciar();
  }

  @override
  void dispose() {
    ServicoApi.instancia.removeListener(_aoAtualizar);
    ServicoApi.instancia.parar();
    super.dispose();
  }

  void _aoAtualizar() {
    final l = ServicoApi.instancia.leituras;
    if (!mounted) return;
    setState(() {
      tempInterna = l.tempInterior ?? tempInterna;
      tempExterna = l.tempExterior ?? tempExterna;
      humidadeRelativa = (l.humidadeAr ?? humidadeRelativa.toDouble()).round();
      humidadeSolo = (l.humidadeSolo ?? humidadeSolo.toDouble()).round();
    });
  }

  Future<bool> _enviarComando(String atuador, bool ligar) async {
    final ok = await ServicoApi.instancia.comandar(atuador, ligar);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Falha ao enviar o comando ao servidor'),
          backgroundColor: Colors.red,
        ),
      );
    }
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: abaSelecionada,
        children: [
          // Índice 0: Painel Principal
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 16),
                  _buildBannerBoasVindas(),
                  const SizedBox(height: 16),
                  _buildCardTemperaturaPrincipal(),
                  const SizedBox(height: 14),
                  _buildGrelhaSensores(),
                  const SizedBox(height: 20),
                  const Text(
                    'Controles Rápidos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E2923),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildGrelhaControles(),
                  const SizedBox(height: 16),
                  _buildBarraProximaRega(),
                ],
              ),
            ),
          ),
          // Índice 1: Sensores
          const SensoresPage(),
          // Índice 2: Automação
          const AutomacaoPage(),
          // Índice 3: Histórico (dinâmico com limite)
          HistoricoPage(eventos: eventos),
          // Índice 4: Perfil
          const PerfilPage(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  /// Cabeçalho com título, estado da ligação e temperatura exterior
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(Icons.eco_rounded, color: Color(0xFF3E9C62), size: 32),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Estufa Central',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF3E9C62),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Conectada • Automático',
                      style: TextStyle(fontSize: 12, color: Color(0xFF5D6B62)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        // Chip com dados do Exterior
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEDF2EC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.black.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              const Icon(Icons.wb_sunny_rounded,
                  color: Color(0xFFE5A93B), size: 16),
              const SizedBox(width: 6),
              Text(
                'Exterior: ${tempExterna.toStringAsFixed(0)}°C',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF2D3831),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Cartão de boas-vindas
  Widget _buildBannerBoasVindas() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Olá, bem-vindo!',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Sua estufa está saudável e otimizada',
                  style: TextStyle(fontSize: 13, color: Color(0xFF637067)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F4EC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.grass_rounded,
              color: Color(0xFF3E9C62),
              size: 36,
            ),
          ),
        ],
      ),
    );
  }

  /// Cartão central com o Gauge (medidor circular) de temperatura
  Widget _buildCardTemperaturaPrincipal() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: _cardDecoration(),
      child: Center(
        child: SizedBox(
          width: 220,
          height: 190,
          child: CustomPaint(
            painter: _GaugePainter(
              value: tempInterna,
              min: 0,
              max: 40,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${tempInterna.toStringAsFixed(1)}°C',
                      style: const TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF132018),
                      ),
                    ),
                    const Text(
                      'Temperatura Ideal',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5D6B62),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.water_drop_outlined,
                            size: 16, color: Color(0xFF4C7D60)),
                        const SizedBox(width: 4),
                        Text(
                          '$humidadeRelativa% UR',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3C4B42),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Grelha 2x2 com os cartões de sensores reais
  Widget _buildGrelhaSensores() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SensorCard(
                icon: Icons.water_drop_outlined,
                iconColor: const Color(0xFF3E9C62),
                iconBg: const Color(0xFFE7F4EB),
                valor: '$humidadeRelativa%',
                tagTexto: 'Humidade Ar',
                tagBg: const Color(0xFFE7F4EB),
                tagColor: const Color(0xFF2D7A4B),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SensorCard(
                icon: Icons.grass_rounded,
                iconColor: const Color(0xFF4A90E2),
                iconBg: const Color(0xFFEAF2FC),
                valor: '$humidadeSolo%',
                tagTexto: 'Humidade Solo',
                tagBg: const Color(0xFFEAF2FC),
                tagColor: const Color(0xFF2F6EB5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SensorCard(
                icon: Icons.device_thermostat_rounded,
                iconColor: const Color(0xFFE5A93B),
                iconBg: const Color(0xFFFDF5E6),
                valor: '${tempExterna.toStringAsFixed(1)} °C',
                tagTexto: 'Temp. Exterior',
                tagBg: const Color(0xFFFDF5E6),
                tagColor: const Color(0xFFB57C1D),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SensorCard(
                icon: Icons.air_rounded,
                iconColor: const Color(0xFF5D6B62),
                iconBg: const Color(0xFFEDF1EE),
                valor: ventilacaoAtiva ? 'Ligado' : 'Desligado',
                tagTexto: 'Exaustor',
                tagBg: const Color(0xFFEDF1EE),
                tagColor: const Color(0xFF49544D),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Linha com os controlos rápidos reais (Irrigação e Ventilação)
  Widget _buildGrelhaControles() {
    return Row(
      children: [
        Expanded(
          child: _ControlCard(
            icon: Icons.opacity_rounded,
            titulo: 'Irrigação',
            estado: irrigacaoAtiva,
            onChanged: (val) async {
              if (!await _enviarComando('bomba', val)) return;
              setState(() => irrigacaoAtiva = val);
              _registarEvento(
                titulo: val
                    ? 'Irrigação ligada (Manual)'
                    : 'Irrigação desligada (Manual)',
                detalhe: 'Alterado através do Painel',
                icon: Icons.opacity_rounded,
                cor: val ? const Color(0xFF4A90E2) : const Color(0xFF5D6B62),
                bg: val ? const Color(0xFFEAF2FC) : const Color(0xFFEDF1EE),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ControlCard(
            icon: ventilacaoAtiva
                ? Icons.air_rounded
                : Icons.mode_fan_off_outlined,
            titulo: 'Ventilação',
            estado: ventilacaoAtiva,
            onChanged: (val) async {
              if (!await _enviarComando('ventoinha', val)) return;
              setState(() => ventilacaoAtiva = val);
              _registarEvento(
                titulo: val
                    ? 'Ventilação ligada (Manual)'
                    : 'Ventilação desligada (Manual)',
                detalhe: 'Alterado através do Painel',
                icon: val ? Icons.air_rounded : Icons.mode_fan_off_outlined,
                cor: val ? const Color(0xFF3E9C62) : const Color(0xFF5D6B62),
                bg: val ? const Color(0xFFE7F4EB) : const Color(0xFFEDF1EE),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Barra inferior de próxima rega programada
  Widget _buildBarraProximaRega() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, size: 18, color: Color(0xFF3E9C62)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Próxima Rega: Hoje às 19:30 (Automático)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 60,
              height: 6,
              child: LinearProgressIndicator(
                value: 0.65,
                backgroundColor: Colors.grey.shade300,
                valueColor: const AlwaysStoppedAnimation(Color(0xFF3E9C62)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Barra de navegação inferior
  Widget _buildBottomNav() {
    return NavigationBar(
      selectedIndex: abaSelecionada,
      onDestinationSelected: (index) => setState(() => abaSelecionada = index),
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFE7F4EB),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.grid_view_rounded),
          label: 'Painel',
        ),
        NavigationDestination(
          icon: Icon(Icons.thermostat_rounded),
          label: 'Sensores',
        ),
        NavigationDestination(
          icon: Icon(Icons.sync_alt_rounded),
          label: 'Automação',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_rounded),
          label: 'Histórico',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          label: 'Perfil',
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}

/// Widget reutilizável para cada cartão de sensor
class _SensorCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String valor;
  final String tagTexto;
  final Color tagBg;
  final Color tagColor;

  const _SensorCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.valor,
    required this.tagTexto,
    required this.tagBg,
    required this.tagColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: tagBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    tagTexto,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: tagColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget reutilizável para cada controlo rápido (Switch)
class _ControlCard extends StatelessWidget {
  final IconData icon;
  final String titulo;
  final bool estado;
  final ValueChanged<bool> onChanged;

  const _ControlCard({
    required this.icon,
    required this.titulo,
    required this.estado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 22,
            color: estado ? const Color(0xFF3E9C62) : const Color(0xFF7B8780),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  estado ? 'Ativo' : 'Inativo',
                  style: TextStyle(
                    fontSize: 11,
                    color: estado ? const Color(0xFF3E9C62) : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: estado,
              activeColor: Colors.white,
              activeTrackColor: const Color(0xFF3E9C62),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Desenha o arco circular com gradiente para a temperatura
class _GaugePainter extends CustomPainter {
  final double value;
  final double min;
  final double max;

  _GaugePainter({required this.value, required this.min, required this.max});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 10);
    final radius = math.min(size.width, size.height) / 2 - 12;
    const startAngle = math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    final trackPaint = Paint()
      ..color = const Color(0xFFE3EAE4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      trackPaint,
    );

    final progress = ((value - min) / (max - min)).clamp(0.0, 1.0);
    final activeSweep = sweepAngle * progress;

    final activePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1F7A63), Color(0xFF66C27D)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      activeSweep,
      false,
      activePaint,
    );

    // Indicador circular (bolinha) na ponta do arco
    final thumbAngle = startAngle + activeSweep;
    final thumbPos = Offset(
      center.dx + radius * math.cos(thumbAngle),
      center.dy + radius * math.sin(thumbAngle),
    );

    canvas.drawCircle(thumbPos, 10, Paint()..color = Colors.white);
    canvas.drawCircle(thumbPos, 6, Paint()..color = const Color(0xFF4CA86B));
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.value != value;
}