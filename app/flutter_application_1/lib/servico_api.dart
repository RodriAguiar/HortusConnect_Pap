import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Leituras {
  final double? tempInterior;
  final double? tempExterior;
  final double? humidadeAr;
  final double? humidadeSolo;
  final double? chuva;
  final double? nivelTanque;

  const Leituras({
    this.tempInterior,
    this.tempExterior,
    this.humidadeAr,
    this.humidadeSolo,
    this.chuva,
    this.nivelTanque,
  });

  static const Leituras vazio = Leituras();

  factory Leituras.deJson(Map<String, dynamic> json) {
    final s = (json['sensores'] as Map<String, dynamic>?) ?? {};
    double? valor(String nome) =>
        ((s[nome] as Map<String, dynamic>?)?['valor'] as num?)?.toDouble();

    return Leituras(
      tempInterior: valor('temperatura_interior'),
      tempExterior: valor('temperatura_exterior'),
      humidadeAr: valor('humidade_ar'),
      humidadeSolo: valor('humidade_solo'),
      chuva: valor('chuva'),
      nivelTanque: valor('nivel_tanque'),
    );
  }
}

class ServicoApi extends ChangeNotifier {
  ServicoApi._();
  static final ServicoApi instancia = ServicoApi._();

  // Passados com --dart-define ao correr a app (não ficam no código nem no Git)
  String baseUrl = const String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://192.168.1.50:1880',
  );
  static const String _apiKey = String.fromEnvironment('API_KEY');

  Leituras leituras = Leituras.vazio;
  bool nodeRedOnline = false;
  DateTime? ultimaAtualizacao;
  String? erro;
  Timer? _timer;

  Map<String, String> get _cabecalhos => {
        'X-API-Key': _apiKey,
        'Content-Type': 'application/json',
      };

  void iniciar() {
    _timer ??= Timer.periodic(const Duration(seconds: 5), (_) => atualizar());
    atualizar();
  }

  void parar() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> atualizar() async {
    try {
      final r = await http
          .get(Uri.parse('$baseUrl/api/sensores'), headers: _cabecalhos)
          .timeout(const Duration(seconds: 4));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      leituras = Leituras.deJson(jsonDecode(r.body) as Map<String, dynamic>);
      nodeRedOnline = true;
      erro = null;
      ultimaAtualizacao = DateTime.now();
    } catch (e) {
      debugPrint('Erro API: $e');
      nodeRedOnline = false;
      erro = e.toString();
    }
    notifyListeners();
  }

  /// atuador: 'bomba' ou 'ventoinha'. Devolve true se o servidor aceitou.
  Future<bool> comandar(String atuador, bool ligar) async {
    try {
      final r = await http
          .post(
            Uri.parse('$baseUrl/api/controlo/$atuador'),
            headers: _cabecalhos,
            body: jsonEncode({'estado': ligar}),
          )
          .timeout(const Duration(seconds: 4));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}