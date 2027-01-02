import 'dart:math' as math;
import 'package:flutter/material.dart';

class EventoLog {
  final String hora;
  final String data;
  final String titulo;
  final String detalhe;
  final IconData icon;
  final Color cor;
  final Color bg;

  const EventoLog({
    required this.hora,
    required this.data,
    required this.titulo,
    required this.detalhe,
    required this.icon,
    required this.cor,
    required this.bg,
  });
}

class HistoricoPage extends StatefulWidget {
  final List<EventoLog> eventos;

  const HistoricoPage({
    super.key,
    required this.eventos,
  });

  @override
  State<HistoricoPage> createState() => _HistoricoPageState();
}

class _HistoricoPageState extends State<HistoricoPage> {
  static const int _limiteInicial = 5;
  static const int _limiteExpandido = 35; // dentro de 25–45 registos

  // 0 = 24h, 1 = 7 dias, 2 = 30 dias
  int periodoSelecionado = 0;
  bool mostrarTodos = false;

  final List<String> periodos = ['24h', '7 dias', '30 dias'];

  // Dados simulados por período (prontos para ligar à API do Node-RED / BD)
  final Map<int, List<double>> tempInternaPorPeriodo = {
    0: [20.5, 19.8, 21.0, 24.2, 27.5, 26.8, 24.5, 22.1],
    1: [23.0, 24.5, 25.2, 22.8, 24.0, 25.5, 24.5],
    2: [22.1, 23.4, 24.8, 23.9, 25.1, 24.2, 24.5, 23.7],
  };

  final Map<int, List<double>> tempExternaPorPeriodo = {
    0: [15.2, 14.5, 16.0, 18.5, 21.0, 20.2, 18.0, 16.4],
    1: [17.0, 18.2, 19.1, 16.5, 17.8, 19.0, 18.0],
    2: [16.2, 17.1, 18.5, 17.4, 18.8, 17.9, 18.0, 17.2],
  };

  final Map<int, List<String>> labelsPorPeriodo = {
    0: ['00h', '03h', '06h', '09h', '12h', '15h', '18h', '21h'],
    1: ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'],
    2: ['S1', 'S2', 'S3', 'S4', 'S5', 'S6', 'S7', 'S8'],
  };

  @override
  Widget build(BuildContext context) {
    final List<double> interna = tempInternaPorPeriodo[periodoSelecionado]!;
    final List<double> externa = tempExternaPorPeriodo[periodoSelecionado]!;
    final List<String> labels = labelsPorPeriodo[periodoSelecionado]!;

    final double media = interna.reduce((a, b) => a + b) / interna.length;
    final double minima = interna.reduce(math.min);
    final double maxima = interna.reduce(math.max);
    final int totalRegas = periodoSelecionado == 0
        ? widget.eventos
            .where((e) =>
                e.data == 'Hoje' &&
                e.titulo.toLowerCase().contains('irriga'))
            .length
        : (periodoSelecionado == 1 ? 11 : 46);

    final List<EventoLog> eventosLimitados =
        widget.eventos.take(_limiteExpandido).toList();
    final List<EventoLog> eventosVisiveis = mostrarTodos
        ? eventosLimitados
        : eventosLimitados.take(_limiteInicial).toList();
    final int restantes = eventosLimitados.length - _limiteInicial;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildSeletorPeriodo(),
            const SizedBox(height: 16),
            _buildCardGrafico(interna, externa, labels),
            const SizedBox(height: 14),
            _buildResumoMetricas(media, minima, maxima, totalRegas),
            const SizedBox(height: 22),

            // SECÇÃO: REGISTO DE EVENTOS
            Row(
              children: [
                const Icon(Icons.history_rounded,
                    size: 20, color: Color(0xFF3E9C62)),
                const SizedBox(width: 8),
                const Text(
                  'Registo de Eventos',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E2923),
                  ),
                ),
                const Spacer(),
                Text(
                  '${eventosVisiveis.length}/${eventosLimitados.length}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF7B8780),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (eventosVisiveis.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Sem eventos registados ainda.',
                    style: TextStyle(color: Color(0xFF637067)),
                  ),
                ),
              )
            else ...[
              ...eventosVisiveis.map(
                (evento) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _EventoCard(evento: evento),
                ),
              ),
              if (restantes > 0)
                Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        setState(() => mostrarTodos = !mostrarTodos),
                    icon: Icon(
                      mostrarTodos
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: const Color(0xFF3E9C62),
                    ),
                    label: Text(
                      mostrarTodos
                          ? 'Mostrar menos (últimos $_limiteInicial)'
                          : 'Ver mais (+$restantes até $_limiteExpandido)',
                      style: const TextStyle(
                        color: Color(0xFF3E9C62),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Histórico',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A241E),
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Evolução da estufa e ações registadas',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF5D6B62)),
        ),
      ],
    );
  }

  Widget _buildSeletorPeriodo() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EDE8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(periodos.length, (index) {
          final bool ativo = periodoSelecionado == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => periodoSelecionado = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: ativo ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: ativo
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  periodos[index],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: ativo ? FontWeight.bold : FontWeight.w500,
                    color: ativo
                        ? const Color(0xFF1A241E)
                        : const Color(0xFF5D6B62),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCardGrafico(
    List<double> interna,
    List<double> externa,
    List<String> labels,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Temperatura (°C)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A241E),
                ),
              ),
              Row(
                children: [
                  _LegendaPonto(cor: Color(0xFF3E9C62), texto: 'Interior'),
                  SizedBox(width: 12),
                  _LegendaPonto(cor: Color(0xFF4A90E2), texto: 'Exterior'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              painter: _LineChartPainter(
                serieInterna: interna,
                serieExterna: externa,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: labels
                .map(
                  (label) => Text(
                    label,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF7B8780),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResumoMetricas(
    double media,
    double minima,
    double maxima,
    int totalRegas,
  ) {
    return Row(
      children: [
        Expanded(
          child: _ResumoMiniCard(
            titulo: 'Média Int.',
            valor: '${media.toStringAsFixed(1)}°C',
            icon: Icons.thermostat_rounded,
            cor: const Color(0xFF3E9C62),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ResumoMiniCard(
            titulo: 'Mín / Máx',
            valor: '${minima.round()}° / ${maxima.round()}°',
            icon: Icons.height_rounded,
            cor: const Color(0xFFE5A93B),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ResumoMiniCard(
            titulo: 'Regas',
            valor: '$totalRegas',
            icon: Icons.opacity_rounded,
            cor: const Color(0xFF4A90E2),
          ),
        ),
      ],
    );
  }
}

class _LegendaPonto extends StatelessWidget {
  final Color cor;
  final String texto;

  const _LegendaPonto({required this.cor, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          texto,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF5D6B62)),
        ),
      ],
    );
  }
}

class _ResumoMiniCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icon;
  final Color cor;

  const _ResumoMiniCard({
    required this.titulo,
    required this.valor,
    required this.icon,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: cor, size: 20),
          const SizedBox(height: 6),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A241E),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            titulo,
            style: const TextStyle(fontSize: 11, color: Color(0xFF637067)),
          ),
        ],
      ),
    );
  }
}

class _EventoCard extends StatelessWidget {
  final EventoLog evento;

  const _EventoCard({required this.evento});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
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
            decoration: BoxDecoration(color: evento.bg, shape: BoxShape.circle),
            child: Icon(evento.icon, color: evento.cor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  evento.titulo,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  evento.detalhe,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF637067),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                evento.hora,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A241E),
                ),
              ),
              Text(
                evento.data,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF7B8780),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Desenha o gráfico de linhas comparativo (Interior vs. Exterior)
class _LineChartPainter extends CustomPainter {
  final List<double> serieInterna;
  final List<double> serieExterna;

  _LineChartPainter({
    required this.serieInterna,
    required this.serieExterna,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double minVal = 12.0;
    const double maxVal = 30.0;

    final gridPaint = Paint()
      ..color = const Color(0xFFEDF1EE)
      ..strokeWidth = 1;

    for (int i = 0; i <= 3; i++) {
      final double y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    _desenharLinha(
      canvas,
      size,
      serieExterna,
      minVal,
      maxVal,
      const Color(0xFF4A90E2),
      preencherArea: false,
    );

    _desenharLinha(
      canvas,
      size,
      serieInterna,
      minVal,
      maxVal,
      const Color(0xFF3E9C62),
      preencherArea: true,
    );
  }

  void _desenharLinha(
    Canvas canvas,
    Size size,
    List<double> dados,
    double minVal,
    double maxVal,
    Color cor, {
    required bool preencherArea,
  }) {
    if (dados.length < 2) return;

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < dados.length; i++) {
      final double x = size.width * (i / (dados.length - 1));
      final double norm = ((dados[i] - minVal) / (maxVal - minVal)).clamp(0, 1);
      final double y = size.height - (norm * size.height);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    if (preencherArea) {
      fillPath.lineTo(size.width, size.height);
      fillPath.close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cor.withOpacity(0.22), cor.withOpacity(0.01)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(fillPath, fillPaint);
    }

    final linePaint = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = cor;
    for (int i = 0; i < dados.length; i++) {
      final double x = size.width * (i / (dados.length - 1));
      final double norm = ((dados[i] - minVal) / (maxVal - minVal)).clamp(0, 1);
      final double y = size.height - (norm * size.height);
      canvas.drawCircle(Offset(x, y), 3.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.serieInterna != serieInterna ||
      oldDelegate.serieExterna != serieExterna;
}