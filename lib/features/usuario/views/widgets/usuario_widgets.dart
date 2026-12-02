import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/formatos.dart';
import '../../../../core/tema.dart';
import '../../../../shared/views/widgets/ui.dart';
import '../../models/candidatura.dart';
import '../../models/perfis.dart';

/// Abre o seletor do sistema e devolve o PDF escolhido (ou `null`).
typedef EscolherDocumento = Future<DocumentoAnexo?> Function();

/// Abre um endereço fora do aplicativo; `false` se não conseguir.
typedef AbrirEndereco = Future<bool> Function(Uri endereco);

Future<DocumentoAnexo?> escolherPdf() async {
  final arquivo = await FilePicker.pickFile(
    dialogTitle: 'Escolha a documentação em PDF',
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
  if (arquivo == null) return null;
  return DocumentoAnexo(nome: arquivo.name, bytes: await arquivo.readAsBytes());
}

Future<bool> abrirNoNavegador(Uri endereco) =>
    launchUrl(endereco, mode: LaunchMode.externalApplication);

/// R$ 95,00
String formatarMoeda(double valor) {
  final partes = valor.toStringAsFixed(2).split('.');
  final inteiro = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'R\$ $inteiro,${partes[1]}';
}

/// 95,00 (para preencher campos de valor).
String valorParaCampo(double valor) =>
    valor <= 0 ? '' : valor.toStringAsFixed(2).replaceAll('.', ',');

/// (62) 99999-0000
String formatarTelefone(String telefone) {
  final d = telefone.replaceAll(RegExp(r'\D'), '');
  if (d.length == 11) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
  }
  if (d.length == 10) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
  }
  return telefone;
}

/// 2,4 MB
String formatarTamanho(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
}

/// Selo colorido do status da candidatura.
class SeloCandidatura extends StatelessWidget {
  const SeloCandidatura(this.status, {super.key});

  final StatusCandidatura status;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final (fundo, cor) = switch (status) {
      StatusCandidatura.pendente => (AppCores.ambarFundo, AppCores.ambarTexto),
      StatusCandidatura.emAnalise => (AppCores.azulFundo, AppCores.azulTexto),
      StatusCandidatura.aprovada => (AppCores.verdeFundo, AppCores.verdeTexto),
      StatusCandidatura.reprovada => (
        cores.errorContainer,
        cores.onErrorContainer,
      ),
    };
    return Selo(texto: status.rotulo, fundo: fundo, cor: cor);
  }
}

/// Lista suspensa com as categorias de habilitação.
class CampoCategoria extends StatelessWidget {
  const CampoCategoria({
    super.key,
    required this.valor,
    required this.onChanged,
    this.rotulo = 'Categoria',
    this.validator,
  });

  final String? valor;
  final ValueChanged<String?> onChanged;
  final String rotulo;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    // Recria o campo quando o valor muda por fora (carga ou limpeza).
    key: ValueKey(valor),
    initialValue: valor,
    onChanged: onChanged,
    validator: validator,
    decoration: InputDecoration(labelText: rotulo),
    items: [
      for (final categoria in categoriasCnh)
        DropdownMenuItem(value: categoria, child: Text('Categoria $categoria')),
    ],
  );
}

/// Campo que abre o calendário para escolher a data de nascimento.
class CampoDataNascimento extends StatelessWidget {
  const CampoDataNascimento({
    super.key,
    required this.valor,
    required this.onChanged,
    this.erro,
  });

  final DateTime? valor;
  final ValueChanged<DateTime?> onChanged;
  final String? erro;

  Future<void> _escolher(BuildContext context) async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: valor ?? DateTime(hoje.year - 18, hoje.month, hoje.day),
      firstDate: DateTime(1900),
      lastDate: hoje.subtract(const Duration(days: 1)),
      helpText: 'Data de nascimento',
    );
    if (data != null) onChanged(data);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(AppMedidas.raioControle),
    onTap: () => _escolher(context),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: 'Data de nascimento (opcional)',
        errorText: erro,
        suffixIcon: valor == null
            ? const Icon(Icons.calendar_today_outlined)
            : IconButton(
                tooltip: 'Limpar data',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => onChanged(null),
              ),
      ),
      child: Text(valor == null ? 'Escolher data' : Formatos.data(valor!)),
    ),
  );
}

/// Linha de informação com ícone (detalhes de instrutor, aluno...).
class LinhaInfo extends StatelessWidget {
  const LinhaInfo({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.valor,
  });

  final IconData icone;
  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: tema.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rotulo,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(valor.isEmpty ? 'Não informado' : valor),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado de erro com "Tentar novamente", como nas telas dos outros módulos.
class ErroComNovaTentativa extends StatelessWidget {
  const ErroComNovaTentativa({
    super.key,
    required this.mensagem,
    required this.onTentar,
  });

  final String mensagem;
  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: EstadoVazio(
        icone: Icons.cloud_off_rounded,
        titulo: mensagem,
        acao: FilledButton.icon(
          onPressed: onTentar,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Tentar novamente'),
        ),
      ),
    ),
  );
}
