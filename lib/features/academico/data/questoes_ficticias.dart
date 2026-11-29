import '../models/questao.dart';

/// Banco inicial de questões enquanto a integração com a API não é feita.
class QuestoesFicticias {
  QuestoesFicticias._();

  static Questao _questao(
    int id,
    String categoria,
    String enunciado,
    List<String> opcoes, {
    required int correta,
  }) => Questao(
    id: id,
    enunciado: enunciado,
    categoria: categoria,
    opcoes: [
      for (var indice = 0; indice < opcoes.length; indice++)
        Opcao(
          id: id * 10 + indice + 1,
          texto: opcoes[indice],
          correta: indice == correta,
        ),
    ],
  );

  static List<Questao> questoes() => [
    _questao(
      1,
      'Legislação',
      'Onde não houver sinalização, qual é a velocidade máxima em uma via arterial?',
      ['30 km/h', '40 km/h', '60 km/h', '80 km/h'],
      correta: 2,
    ),
    _questao(
      2,
      'Legislação',
      'Dirigir veículo sem possuir CNH ou Permissão para Dirigir é infração:',
      ['Leve', 'Média', 'Grave', 'Gravíssima'],
      correta: 3,
    ),
    _questao(
      3,
      'Legislação',
      'Quantos pontos uma infração gravíssima soma no prontuário do condutor?',
      ['3 pontos', '4 pontos', '5 pontos', '7 pontos'],
      correta: 3,
    ),
    _questao(4, 'Legislação', 'O uso do cinto de segurança é obrigatório:', [
      'Apenas para o condutor, em rodovias',
      'Para condutor e passageiros, em todas as vias',
      'Apenas para passageiros do banco da frente',
      'Somente em viagens longas',
    ], correta: 1),
    _questao(
      5,
      'Legislação',
      'Em uma rotatória sem sinalização, a preferência de passagem é:',
      [
        'De quem está entrando na rotatória',
        'Do veículo de maior porte',
        'De quem já está circulando por ela',
        'De quem vem pela direita, sempre',
      ],
      correta: 2,
    ),
    _questao(
      6,
      'Legislação',
      'A placa de regulamentação R-1, octogonal e vermelha, indica:',
      [
        'Dê a preferência',
        'Parada obrigatória',
        'Proibido estacionar',
        'Sentido proibido',
      ],
      correta: 1,
    ),
    _questao(
      7,
      'Direção defensiva',
      'Ao perceber que o veículo está aquaplanando, o condutor deve:',
      [
        'Frear bruscamente',
        'Acelerar para sair da lâmina d’água',
        'Segurar firme o volante e tirar o pé do acelerador, sem frear bruscamente',
        'Virar o volante rapidamente para o acostamento',
      ],
      correta: 2,
    ),
    _questao(
      8,
      'Direção defensiva',
      'Para manter distância segura do veículo da frente em pista seca, recomenda-se:',
      [
        'A regra dos dois segundos',
        'Ficar a um metro de distância',
        'Manter a mesma velocidade do veículo da frente, colado nele',
        'Usar o farol alto para ser visto',
      ],
      correta: 0,
    ),
    _questao(
      9,
      'Primeiros socorros',
      'Ao chegar a um local de acidente, a primeira providência deve ser:',
      [
        'Retirar as vítimas dos veículos',
        'Sinalizar o local para evitar novos acidentes',
        'Oferecer água às vítimas',
        'Fotografar o acidente',
      ],
      correta: 1,
    ),
    _questao(
      10,
      'Primeiros socorros',
      'Em um acidente com motociclista caído, o capacete:',
      [
        'Deve ser retirado imediatamente para facilitar a respiração',
        'Deve ser retirado apenas se a vítima pedir',
        'Não deve ser retirado por quem não é socorrista treinado',
        'Deve ser retirado e colocado sob a cabeça da vítima',
      ],
      correta: 2,
    ),
    _questao(
      11,
      'Meio ambiente',
      'Qual atitude ajuda a reduzir a emissão de poluentes pelo veículo?',
      [
        'Manter o motor regulado e fazer as revisões',
        'Acelerar com o carro parado para aquecer o motor',
        'Retirar o catalisador',
        'Rodar com os pneus abaixo da calibragem',
      ],
      correta: 0,
    ),
    _questao(
      12,
      'Mecânica básica',
      'A luz de pressão do óleo acesa no painel com o motor em funcionamento indica que o condutor deve:',
      [
        'Continuar a viagem normalmente',
        'Parar e desligar o motor assim que possível',
        'Completar o radiador com água',
        'Aumentar a velocidade para lubrificar o motor',
      ],
      correta: 1,
    ),
  ];
}
