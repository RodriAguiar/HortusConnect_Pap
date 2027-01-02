import 'package:flutter/material.dart';
import '../servico_api.dart';

class SensoresPage extends StatefulWidget {
  const SensoresPage({super.key});

  @override
  State<SensoresPage> createState() => _SensoresPageState();
}

class _SensoresPageState extends State<SensoresPage> {
  double tempInterna = 0;
  int humidadeArInterna = 0;
  int humidadeSolo = 0;

  double tempExterna = 0;
  int humidadeArExterna = 0; // ainda sem sensor na API (ver nota abaixo)
  String estadoTempo = '--';
  bool chuvaDetetada = false;

  String ultimaAtualizacao = '--';

  @override
  void initState() {
    super.initState();
    ServicoApi.instancia.addListener(_sincronizar);
    _sincronizar();
  }

  @override
  void dispose() {
    ServicoApi.instancia.removeListener(_sincronizar);
    super.dispose();
  }

  void _sincronizar() {
    if (!mounted) return;
    final api = ServicoApi.instancia;
    final l = api.leituras;
    final t = api.ultimaAtualizacao;
    String dois(int n) => n.toString().padLeft(2, '0');

    setState(() {
      tempInterna = l.tempInterior ?? tempInterna;
      tempExterna = l.tempExterior ?? tempExterna;
      humidadeArInterna =
          (l.humidadeAr ?? humidadeArInterna.toDouble()).round();
      humidadeSolo = (l.humidadeSolo ?? humidadeSolo.toDouble()).round();
      chuvaDetetada = (l.chuva ?? 0) > 0;
      estadoTempo = chuvaDetetada ? 'Chuva' : 'Sem chuva';
      ultimaAtualizacao = t == null
          ? 'sem ligação ao servidor'
          : '${dois(t.hour)}:${dois(t.minute)}:${dois(t.second)}';
    });
  }

  Future<void> _atualizarDados() async {
    await ServicoApi.instancia.atualizar();
    if (!mounted) return;
    final online = ServicoApi.instancia.nodeRedOnline;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(online
            ? 'Leituras dos sensores atualizadas'
            : 'Sem ligação ao servidor'),
        duration: const Duration(seconds: 2),
        backgroundColor: online ? const Color(0xFF3E9C62) : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double diffTemp = tempInterna - tempExterna;
    final int diffHum = humidadeArInterna - humidadeArExterna;

    return SafeArea(
      child: RefreshIndicator(
        color: const Color(0xFF3E9C62),
        onRefresh: () async => _atualizarDados(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              _buildComparativoCard(diffTemp, diffHum),
              const SizedBox(height: 22),

              // SECÇÃO INTERIOR
              _buildSectionTitle(
                titulo: 'Interior da Estufa',
                subtitulo: 'DHT22 • Solo',
                icon: Icons.home_outlined,
                cor: const Color(0xFF3E9C62),
              ),
              const SizedBox(height: 12),
              _SensorDetailTile(
                icon: Icons.thermostat_rounded,
                iconColor: const Color(0xFF3E9C62),
                iconBg: const Color(0xFFE7F4EB),
                titulo: 'Temperatura do Ar',
                valor: '${tempInterna.toStringAsFixed(1)} °C',
                estadoTexto: 'Ideal',
                estadoColor: const Color(0xFF2D7A4B),
                estadoBg: const Color(0xFFE7F4EB),
                progresso: (tempInterna / 40).clamp(0.0, 1.0),
                minLabel: '0°C',
                maxLabel: '40°C',
              ),
              const SizedBox(height: 12),
              _SensorDetailTile(
                icon: Icons.water_drop_outlined,
                iconColor: const Color(0xFF3E9C62),
                iconBg: const Color(0xFFE7F4EB),
                titulo: 'Humidade do Ar',
                valor: '$humidadeArInterna %',
                estadoTexto: 'Adequada',
                estadoColor: const Color(0xFF2D7A4B),
                estadoBg: const Color(0xFFE7F4EB),
                progresso: humidadeArInterna / 100,
                minLabel: '0%',
                maxLabel: '100%',
              ),
              const SizedBox(height: 12),
              _SensorDetailTile(
                icon: Icons.grass_rounded,
                iconColor: const Color(0xFF4A90E2),
                iconBg: const Color(0xFFEAF2FC),
                titulo: 'Humidade do Solo',
                valor: '$humidadeSolo %',
                estadoTexto: humidadeSolo < 35
                    ? 'Seco'
                    : (humidadeSolo > 75 ? 'Encharcado' : 'Húmido'),
                estadoColor: const Color(0xFF2F6EB5),
                estadoBg: const Color(0xFFEAF2FC),
                progresso: humidadeSolo / 100,
                minLabel: 'Seco',
                maxLabel: 'Saturado',
              ),

              const SizedBox(height: 24),

              // SECÇÃO EXTERIOR
              _buildSectionTitle(
                titulo: 'Ambiente Exterior',
                subtitulo: 'Estação externa',
                icon: Icons.cloud_outlined,
                cor: const Color(0xFF4A90E2),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ExteriorMiniCard(
                      icon: Icons.device_thermostat_rounded,
                      iconColor: const Color(0xFF4A90E2),
                      iconBg: const Color(0xFFEAF2FC),
                      titulo: 'Temp. Exterior',
                      valor: '${tempExterna.toStringAsFixed(1)} °C',
                      nota: estadoTempo,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ExteriorMiniCard(
                      icon: Icons.water_drop_rounded,
                      iconColor: const Color(0xFF5D6B62),
                      iconBg: const Color(0xFFEDF1EE),
                      titulo: 'Hum. Exterior',
                      valor: '$humidadeArExterna %',
                      nota: chuvaDetetada ? 'Chuva detetada' : 'Sem chuva',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sensores',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A241E),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Última leitura: $ultimaAtualizacao',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF5D6B62)),
            ),
          ],
        ),
        IconButton.filledTonal(
          onPressed: _atualizarDados,
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFFE7F4EB),
            foregroundColor: const Color(0xFF3E9C62),
          ),
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Atualizar leituras',
        ),
      ],
    );
  }

  /// Cartão resumo que compara Interior vs. Exterior
  Widget _buildComparativoCard(double diffTemp, int diffHum) {
    final String sinalTemp = diffTemp >= 0 ? '+' : '';
    final String sinalHum = diffHum >= 0 ? '+' : '';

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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F4EB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.compare_arrows_rounded,
              color: Color(0xFF3E9C62),
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Diferencial Interior vs. Exterior',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5D6B62),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '$sinalTemp${diffTemp.toStringAsFixed(1)} °C',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A241E),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '$sinalHum$diffHum % UR',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A241E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required String titulo,
    required String subtitulo,
    required IconData icon,
    required Color cor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: cor),
        const SizedBox(width: 8),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E2923),
          ),
        ),
        const Spacer(),
        Text(
          subtitulo,
          style: const TextStyle(
            fontSize: 11.5,
            color: Color(0xFF7B8780),
          ),
        ),
      ],
    );
  }
}

/// Cartão detalhado de sensor com barra de progresso
class _SensorDetailTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String titulo;
  final String valor;
  final String estadoTexto;
  final Color estadoColor;
  final Color estadoBg;
  final double progresso;
  final String minLabel;
  final String maxLabel;

  const _SensorDetailTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.titulo,
    required this.valor,
    required this.estadoTexto,
    required this.estadoColor,
    required this.estadoBg,
    required this.progresso,
    required this.minLabel,
    required this.maxLabel,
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
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF5D6B62),
                      ),
                    ),
                    Text(
                      valor,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A241E),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: estadoBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  estadoTexto,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: estadoColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progresso,
              minHeight: 7,
              backgroundColor: const Color(0xFFEDF1EE),
              valueColor: AlwaysStoppedAnimation<Color>(iconColor),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(minLabel,
                  style:
                      const TextStyle(fontSize: 10.5, color: Color(0xFF7B8780))),
              Text(maxLabel,
                  style:
                      const TextStyle(fontSize: 10.5, color: Color(0xFF7B8780))),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cartão compacto para os sensores exteriores
class _ExteriorMiniCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String titulo;
  final String valor;
  final String nota;

  const _ExteriorMiniCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.titulo,
    required this.valor,
    required this.nota,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            titulo,
            style: const TextStyle(fontSize: 12, color: Color(0xFF5D6B62)),
          ),
          const SizedBox(height: 2),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A241E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nota,
            style: const TextStyle(fontSize: 11, color: Color(0xFF7B8780)),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}