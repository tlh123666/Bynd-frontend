import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/activity/presentation/localization/activity_type_localizations.dart';
import 'package:new_jcvital/l10n/generated/app_localizations_pt.dart';
import 'package:new_jcvital/l10n/generated/app_localizations_en.dart';
import '../fixtures/activity_type_catalog.dart';

void main() {
  test('all 140 cached entries match bynd-app descMod without server text', () {
    final pt = AppLocalizationsPtBr();
    final en = AppLocalizationsEn();
    const groups = <(String, String), String>{
      (
        'com GPS',
        'with GPS',
      ): 'corrida caminhada ciclismo mountain-bike trilha corrida-trilha corrida-obstaculos patins esqui esqui-cross snowboard carrinho-corrida golfe disc-golf equitacao remo natacao-aberta caiaque stand-up vela passear-cao carrinho-bebe trajeto cadeira-rodas',
      (
        'distância da máquina',
        'machine distance',
      ): 'spinning assault-bike eliptico escada degraus esteira remo-ergometro ski-erg',
      ('intervalos', 'intervals'): 'pular-corda hiit',
      (
        'tempo e coração',
        'time and heart rate',
      ): 'atletismo patinacao-gelo parkour treino-militar barrys ginastica surfe kitesurfe wakeboard esqui-aquatico mergulho hidroginastica zumba barre danca fisioterapia liberacao sauna banho-gelo massagem pistola-massagem botas-compressao',
      ('5 etapas da prova', '5 race stages'): 'duatlo triatlo',
      (
        'séries e peso',
        'sets and weight',
      ): 'crossfit calistenia musculacao powerlifting funcional f45 kettlebell trx strongman',
      ('16 etapas da prova', '16 race stations'): 'hyrox',
      (
        'rounds',
        'rounds',
      ): 'box-fitness muay-thai mma karate taekwondo judo boxe kickboxing jiu-jitsu luta-olimpica artes-marciais',
      (
        '2 tempos',
        '2 halves',
      ): 'futsal futebol-society futebol handebol rugby futebol-gaelico hurling ultimate',
      (
        'tempo de jogo',
        'game time',
      ): 'futevolei volei-praia beach-tennis volei tenis padel pickleball squash badminton tenis-mesa beisebol softbol criquete spikeball skate escalada motocross automobilismo paintball esgrima capoeira',
      (
        '4 quartos',
        '4 quarters',
      ): 'basquete futebol-americano futebol-australiano hoquei-grama lacrosse netball polo-aquatico',
      ('3 períodos', '3 periods'): 'hoquei-gelo',
      ('4 chukkers', '4 chukkers'): 'polo',
      ('piscina e ritmo', 'pool and pace'): 'natacao',
      ('respiração e calma', 'breathing and calm'):
          'tai-chi respiracao yoga yoga-quente pilates alongamento meditacao',
      (
        'passos e movimento',
        'steps and movement',
      ): 'carregar-bebe brincar-filhos jardinagem limpeza cozinhar trabalho-bracal treinar-alguem musica circo outro',
      ('coração sem movimento', 'heart rate, no movement'):
          'palco falar-publico trabalho-estresse games assistir-esporte',
    };
    final checked = <String>{};
    for (final entry in groups.entries) {
      for (final id in entry.value.split(' ')) {
        final type = ActivityTypeCatalog.findById(id)!;
        expect(activityTypeSubtitle(type, pt), entry.key.$1, reason: id);
        expect(activityTypeSubtitle(type, en), entry.key.$2, reason: id);
        checked.add(id);
      }
    }
    expect(checked, hasLength(140));
  });
}
