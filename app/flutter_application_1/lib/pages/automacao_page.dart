import 'package:flutter/material.dart';

class AutomacaoPage extends StatefulWidget {
  const AutomacaoPage({super.key});

  @override
  State<AutomacaoPage> createState() => _AutomacaoPageState();
}

class _AutomacaoPageState extends State<AutomacaoPage> {
  // Modo geral do sistema
  bool modoAutomatico = true;

  // Limites das regras automáticas (prontos para enviar ao Node-RED / MQTT)
  double tempMaxVentilacao = 28.0; // °C
  double humMinSoloIrrigacao = 35.0; // %
  double humMaxArVentilacao = 80.0; // %

  // Regras ativas
  bool regraTempAtiva = true;
  bool regraSoloAtiva = true;
  bool regraHumArAtiva = false;

  // Agendamentos de rega simulados
  final List<_AgendamentoRega> agendamentos = [
    _AgendamentoRega(
      hora: '07:30',
      duracaoMin: 5,
      dias: 'Todos os dias',
      ativo: true,
    ),
    _AgendamentoRega(
      hora: '19:30',
      duracaoMin: 4,
      dias: 'Seg, Qua, Sex',
      ativo: true,
    ),
  ];

  void _guardarRegras() {
    // Aqui no futuro vais fazer POST / MQTT publish para o Node-RED
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          modoAutomatico
              ? 'Regras enviadas! Ventilação > ${tempMaxVentilacao.round()}°C • Rega < ${humMinSoloIrrigacao.round()}%'
              : 'Estufa definida para Modo Manual',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: const Color(0xFF3E9C62),
      ),
    );
  }

  Future<void> _adicionarAgendamento() async {
    final TimeOfDay? horaEscolhida = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
    );
    if (horaEscolhida == null || !mounted) return;

    final String horaFormatada =
        '${horaEscolhida.hour.toString().padLeft(2, '0')}:${horaEscolhida.minute.toString().padLeft(2, '0')}';

    setState(() {
      agendamentos.add(
        _AgendamentoRega(
          hora: horaFormatada,
          duracaoMin: 5,
          dias: 'Todos os dias',
          ativo: true,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildSeletorModo(),
            const SizedBox(height: 22),

            // SECÇÃO: REGRAS POR SENSORES
            _buildSectionTitle(
              titulo: 'Regras por Sensores',
              subtitulo: modoAutomatico ? 'Ativas' : 'Pausadas',
              icon: Icons.tune_rounded,
              cor: const Color(0xFF3E9C62),
            ),
            const SizedBox(height: 12),

            AnimatedOpacity(
              opacity: modoAutomatico ? 1.0 : 0.5,
              duration: const Duration(milliseconds: 200),
              child: AbsorbPointer(
                absorbing: !modoAutomatico,
                child: Column(
                  children: [
                    _RuleSliderCard(
                      icon: Icons.air_rounded,
                      iconColor: const Color(0xFF3E9C62),
                      iconBg: const Color(0xFFE7F4EB),
                      titulo: 'Ligar Ventilação',
                      subtitulo: 'Quando a temperatura interna subir acima de:',
                      valor: tempMaxVentilacao,
                      min: 18,
                      max: 40,
                      divisions: 22,
                      unidade: '°C',
                      ativo: regraTempAtiva,
                      onToggle: (val) => setState(() => regraTempAtiva = val),
                      onChanged: (val) =>
                          setState(() => tempMaxVentilacao = val),
                    ),
                    const SizedBox(height: 12),
                    _RuleSliderCard(
                      icon: Icons.grass_rounded,
                      iconColor: const Color(0xFF4A90E2),
                      iconBg: const Color(0xFFEAF2FC),
                      titulo: 'Ligar Irrigação',
                      subtitulo: 'Quando a humidade do solo baixar de:',
                      valor: humMinSoloIrrigacao,
                      min: 15,
                      max: 70,
                      divisions: 55,
                      unidade: '%',
                      ativo: regraSoloAtiva,
                      onToggle: (val) => setState(() => regraSoloAtiva = val),
                      onChanged: (val) =>
                          setState(() => humMinSoloIrrigacao = val),
                    ),
                    const SizedBox(height: 12),
                    _RuleSliderCard(
                      icon: Icons.water_drop_outlined,
                      iconColor: const Color(0xFF5D6B62),
                      iconBg: const Color(0xFFEDF1EE),
                      titulo: 'Ventilar por Humidade',
                      subtitulo: 'Quando a humidade do ar passar de:',
                      valor: humMaxArVentilacao,
                      min: 50,
                      max: 95,
                      divisions: 45,
                      unidade: '%',
                      ativo: regraHumArAtiva,
                      onToggle: (val) => setState(() => regraHumArAtiva = val),
                      onChanged: (val) =>
                          setState(() => humMaxArVentilacao = val),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // SECÇÃO: AGENDAMENTOS DE REGA
            Row(
              children: [
                const Icon(Icons.schedule_rounded,
                    size: 20, color: Color(0xFF4A90E2)),
                const SizedBox(width: 8),
                const Text(
                  'Agendamentos de Rega',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E2923),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _adicionarAgendamento,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Adicionar'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF3E9C62),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...agendamentos.asMap().entries.map((entry) {
              final int index = entry.key;
              final _AgendamentoRega item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ScheduleCard(
                  agendamento: item,
                  onToggle: (val) => setState(() => item.ativo = val),
                  onDelete: () => setState(() => agendamentos.removeAt(index)),
                ),
              );
            }),

            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _guardarRegras,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF3E9C62),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.save_rounded, size: 20),
                label: const Text(
                  'Guardar Regras',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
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
          'Automação',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A241E),
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Configura os limites e horários da estufa',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF5D6B62)),
        ),
      ],
    );
  }

  Widget _buildSeletorModo() {
    return Container(
      padding: const EdgeInsets.all(14),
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
              color: modoAutomatico
                  ? const Color(0xFFE7F4EB)
                  : const Color(0xFFEDF1EE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              modoAutomatico ? Icons.auto_mode_rounded : Icons.pan_tool_rounded,
              color: modoAutomatico
                  ? const Color(0xFF3E9C62)
                  : const Color(0xFF5D6B62),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  modoAutomatico ? 'Modo Automático' : 'Modo Manual',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                Text(
                  modoAutomatico
                      ? 'A estufa segue as regras abaixo'
                      : 'Controlo apenas pelos botões do Painel',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF5D6B62)),
                ),
              ],
            ),
          ),
          Switch(
            value: modoAutomatico,
            activeColor: Colors.white,
            activeTrackColor: const Color(0xFF3E9C62),
            onChanged: (val) => setState(() => modoAutomatico = val),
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
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF7B8780)),
        ),
      ],
    );
  }
}

class _RuleSliderCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String titulo;
  final String subtitulo;
  final double valor;
  final double min;
  final double max;
  final int divisions;
  final String unidade;
  final bool ativo;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onChanged;

  const _RuleSliderCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.titulo,
    required this.subtitulo,
    required this.valor,
    required this.min,
    required this.max,
    required this.divisions,
    required this.unidade,
    required this.ativo,
    required this.onToggle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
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
                padding: const EdgeInsets.all(9),
                decoration:
                    BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A241E),
                      ),
                    ),
                    Text(
                      subtitulo,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF637067),
                      ),
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: ativo,
                  activeColor: Colors.white,
                  activeTrackColor: iconColor,
                  onChanged: onToggle,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: valor,
                  min: min,
                  max: max,
                  divisions: divisions,
                  activeColor: ativo ? iconColor : Colors.grey.shade400,
                  onChanged: ativo ? onChanged : null,
                ),
              ),
              Container(
                width: 56,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: ativo ? iconBg : const Color(0xFFEDF1EE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${valor.round()}$unidade',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: ativo ? iconColor : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AgendamentoRega {
  final String hora;
  final int duracaoMin;
  final String dias;
  bool ativo;

  _AgendamentoRega({
    required this.hora,
    required this.duracaoMin,
    required this.dias,
    required this.ativo,
  });
}

class _ScheduleCard extends StatelessWidget {
  final _AgendamentoRega agendamento;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const _ScheduleCard({
    required this.agendamento,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(
              color: Color(0xFFEAF2FC),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.opacity_rounded,
              color: Color(0xFF4A90E2),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${agendamento.hora}  •  ${agendamento.duracaoMin} min',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                Text(
                  agendamento.dias,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF637067)),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: agendamento.ativo,
              activeColor: Colors.white,
              activeTrackColor: const Color(0xFF3E9C62),
              onChanged: onToggle,
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded,
                size: 20, color: Color(0xFF9AA59E)),
            tooltip: 'Remover horário',
          ),
        ],
      ),
    );
  }
}