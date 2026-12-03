import '../models/aula.dart';
import '../models/disponibilidade.dart';
import 'aula_service.dart';
import 'aula_service_local.dart';

/// [AulaService] sobre os dados em memória de [AulaServiceLocal].
///
/// Usado somente nos testes e no modo de demonstração (sem login). As regras
/// continuam em [AulaServiceLocal]; aqui elas só ganham a forma assíncrona
/// do contrato usado pelos ViewModels.
class AulaServiceMemoria implements AulaService {
  AulaServiceMemoria([AulaServiceLocal? local])
    : local = local ?? AulaServiceLocal();

  /// Instância compartilhada com o módulo acadêmico (avaliações locais).
  final AulaServiceLocal local;

  @override
  DateTime get agora => local.agora;

  @override
  Duration get antecedenciaCancelamento =>
      AulaServiceLocal.antecedenciaCancelamento;

  @override
  bool get registraDetalhesLocais => true;

  Future<T> _executar<T>(T Function() acao) async => acao();

  @override
  Future<InstrutorAgenda> instrutor(int id) =>
      _executar(() => local.instrutor(id));

  @override
  Future<List<Aula>> listarAulas(SessaoAulas sessao) =>
      _executar(() => local.listarAulas(sessao));

  @override
  Future<Aula> buscarAula(int id, SessaoAulas sessao) =>
      _executar(() => local.buscarAula(id, sessao));

  @override
  Future<List<Disponibilidade>> listarDisponibilidades(int instrutorId) =>
      _executar(() => local.listarDisponibilidades(instrutorId));

  @override
  Future<List<DateTime>> horariosLivres(
    int instrutorId,
    DateTime data,
    SessaoAulas sessao,
  ) => _executar(() => local.horariosLivres(instrutorId, data, sessao));

  @override
  Future<Aula> solicitar({
    required SessaoAulas sessao,
    required int instrutorId,
    required DateTime inicio,
    required String categoriaVeiculo,
    String local = '',
    String observacoes = '',
  }) => _executar(
    () => this.local.solicitar(
      sessao: sessao,
      instrutorId: instrutorId,
      inicio: inicio,
      categoriaVeiculo: categoriaVeiculo,
      local: local,
      observacoes: observacoes,
    ),
  );

  @override
  String? impedimentoCancelamento(Aula aula) =>
      local.impedimentoCancelamento(aula);

  @override
  String? impedimentoConclusao(Aula aula) => local.impedimentoConclusao(aula);

  @override
  Future<void> cancelar(int id, SessaoAulas sessao) =>
      _executar(() => local.cancelar(id, sessao));

  @override
  Future<void> responder(
    int id,
    SessaoAulas sessao, {
    required bool aceitar,
    String motivo = '',
  }) => _executar(
    () => local.responder(id, sessao, aceitar: aceitar, motivo: motivo),
  );

  @override
  Future<void> concluir(int id, SessaoAulas sessao) =>
      _executar(() => local.concluir(id, sessao));

  @override
  Future<void> salvarDisponibilidade(
    SessaoAulas sessao,
    Disponibilidade disponibilidade,
  ) => _executar(() => local.salvarDisponibilidade(sessao, disponibilidade));

  @override
  Future<void> removerDisponibilidade(int id, SessaoAulas sessao) =>
      _executar(() => local.removerDisponibilidade(id, sessao));
}
