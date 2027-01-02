import 'package:flutter/material.dart';
import '../servico_api.dart';

class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});

  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage> {
  // Configurações de ligação (prontas para ligar ao backend)
  String servidorUrl = ServicoApi.instancia.baseUrl;
  bool nodeRedOnline = false;
  bool mqttOnline = false;
  bool esp32Online = false;

  // Preferências
  String culturaSelecionada = 'Tomate';
  final List<String> culturas = ['Tomate', 'Alface', 'Morangos', 'Personalizado'];

  // Notificações
  bool alertaTempCritica = true;
  bool alertaSoloSeco = true;
  bool alertaFalhaSensor = true;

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
    setState(() => nodeRedOnline = ServicoApi.instancia.nodeRedOnline);
  }

  Future<void> _editarServidor() async {
    final controller = TextEditingController(text: servidorUrl);
    final String? novoUrl = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Endereço do Servidor'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'IP / URL do Node-RED',
            hintText: 'http://192.168.1.50:1880',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF3E9C62),
            ),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (novoUrl != null && novoUrl.isNotEmpty) {
      setState(() => servidorUrl = novoUrl);
      ServicoApi.instancia.baseUrl = novoUrl;
      ServicoApi.instancia.atualizar();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Servidor atualizado para $novoUrl'),
            backgroundColor: const Color(0xFF3E9C62),
          ),
        );
      }
    }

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
            _buildPerfilCard(),
            const SizedBox(height: 22),

            // SECÇÃO: ESTADO DO SISTEMA
            _buildSectionTitle(
              titulo: 'Estado do Sistema',
              icon: Icons.dns_outlined,
              cor: const Color(0xFF3E9C62),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _cardDecoration(),
              child: Column(
                children: [
                  _StatusRow(
                    titulo: 'Node-RED (API)',
                    subtitulo: servidorUrl,
                    online: nodeRedOnline,
                  ),
                  const Divider(height: 20, color: Color(0xFFEDF1EE)),
                  _StatusRow(
                    titulo: 'Mosquitto (MQTT)',
                    subtitulo: 'Broker local • Porta 1883',
                    online: mqttOnline,
                  ),
                  const Divider(height: 20, color: Color(0xFFEDF1EE)),
                  _StatusRow(
                    titulo: 'ESP32 (Estufa Central)',
                    subtitulo: 'DHT22 • Solo • Relés',
                    online: esp32Online,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _editarServidor,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF3E9C62),
                        side: const BorderSide(color: Color(0xFF3E9C62)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Configurar IP do Servidor'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // SECÇÃO: PERFIL DA CULTURA
            _buildSectionTitle(
              titulo: 'Perfil da Cultura',
              icon: Icons.eco_outlined,
              cor: const Color(0xFF3E9C62),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: _cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Seleciona a cultura atual para referência dos valores ideais:',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF637067)),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: culturas.map((cultura) {
                      final bool ativa = culturaSelecionada == cultura;
                      return ChoiceChip(
                        label: Text(cultura),
                        selected: ativa,
                        selectedColor: const Color(0xFFE7F4EB),
                        checkmarkColor: const Color(0xFF2D7A4B),
                        labelStyle: TextStyle(
                          fontWeight:
                              ativa ? FontWeight.bold : FontWeight.normal,
                          color: ativa
                              ? const Color(0xFF2D7A4B)
                              : const Color(0xFF49544D),
                        ),
                        onSelected: (_) =>
                            setState(() => culturaSelecionada = cultura),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // SECÇÃO: NOTIFICAÇÕES
            _buildSectionTitle(
              titulo: 'Alertas e Notificações',
              icon: Icons.notifications_none_rounded,
              cor: const Color(0xFF4A90E2),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: _cardDecoration(),
              child: Column(
                children: [
                  _NotificacaoTile(
                    titulo: 'Temperatura crítica',
                    subtitulo: 'Avisar se passar dos 32°C ou descer dos 10°C',
                    valor: alertaTempCritica,
                    onChanged: (val) =>
                        setState(() => alertaTempCritica = val),
                  ),
                  const Divider(height: 1, color: Color(0xFFEDF1EE)),
                  _NotificacaoTile(
                    titulo: 'Humidade do solo baixa',
                    subtitulo: 'Avisar quando baixar dos 35%',
                    valor: alertaSoloSeco,
                    onChanged: (val) => setState(() => alertaSoloSeco = val),
                  ),
                  const Divider(height: 1, color: Color(0xFFEDF1EE)),
                  _NotificacaoTile(
                    titulo: 'Falha de leitura',
                    subtitulo: 'Avisar se o ESP32 deixar de responder',
                    valor: alertaFalhaSensor,
                    onChanged: (val) =>
                        setState(() => alertaFalhaSensor = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            const Center(
              child: Text(
                'HortusConnect • v1.0.0',
                style: TextStyle(fontSize: 12, color: Color(0xFF7B8780)),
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
          'Perfil',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A241E),
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Definições da app e ligação à estufa',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF5D6B62)),
        ),
      ],
    );
  }

  Widget _buildPerfilCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFE7F4EB),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Color(0xFF3E9C62),
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Administrador',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A241E),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Estufa Central • HortusConnect',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF637067)),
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

class _StatusRow extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final bool online;

  const _StatusRow({
    required this.titulo,
    required this.subtitulo,
    required this.online,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: online ? const Color(0xFF3E9C62) : Colors.redAccent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: online ? const Color(0xFFE7F4EB) : const Color(0xFFFDECEC),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            online ? 'Online' : 'Offline',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: online ? const Color(0xFF2D7A4B) : Colors.redAccent,
            ),
          ),
        ),
      ],
    );
  }
}

class _NotificacaoTile extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final bool valor;
  final ValueChanged<bool> onChanged;

  const _NotificacaoTile({
    required this.titulo,
    required this.subtitulo,
    required this.valor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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
              value: valor,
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