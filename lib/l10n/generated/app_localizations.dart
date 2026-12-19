import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
    Locale('pt', 'BR'),
  ];

  /// No description provided for @goalChoose.
  ///
  /// In pt_BR, this message translates to:
  /// **'Qual é o seu objetivo?'**
  String get goalChoose;

  /// No description provided for @goalChooseNext.
  ///
  /// In pt_BR, this message translates to:
  /// **'Qual objetivo agora?'**
  String get goalChooseNext;

  /// No description provided for @goalYourGoals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus objetivos'**
  String get goalYourGoals;

  /// No description provided for @goalActiveCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, one{1 objetivo ativo} other{{count} objetivos ativos}}'**
  String goalActiveCount(int count);

  /// No description provided for @goalHeroSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cada objetivo cuida dos seus próprios números, sem um passar por cima do outro.'**
  String get goalHeroSummary;

  /// No description provided for @goalOngoing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em andamento'**
  String get goalOngoing;

  /// No description provided for @goalNew.
  ///
  /// In pt_BR, this message translates to:
  /// **'Novo objetivo'**
  String get goalNew;

  /// No description provided for @goalActive.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ativo'**
  String get goalActive;

  /// No description provided for @goalAlreadyActive.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você já tem este'**
  String get goalAlreadyActive;

  /// No description provided for @goalContinue.
  ///
  /// In pt_BR, this message translates to:
  /// **'Continuar'**
  String get goalContinue;

  /// No description provided for @goalOptions.
  ///
  /// In pt_BR, this message translates to:
  /// **'Opções'**
  String get goalOptions;

  /// No description provided for @goalAtlasPlan.
  ///
  /// In pt_BR, this message translates to:
  /// **'Monte com o Atlas'**
  String get goalAtlasPlan;

  /// No description provided for @goalAtlasAsk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Montar com o Atlas'**
  String get goalAtlasAsk;

  /// No description provided for @goalAtlasPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ajude-me a montar um plano para meu objetivo de {name}. Comece perguntando sobre minha rotina e minhas preferências.'**
  String goalAtlasPrompt(String name);

  /// No description provided for @goalSubscription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver BYND ONE'**
  String get goalSubscription;

  /// No description provided for @goalPremiumRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este plano faz parte do BYND ONE.'**
  String get goalPremiumRequired;

  /// No description provided for @goalConfigure.
  ///
  /// In pt_BR, this message translates to:
  /// **'Defina suas metas'**
  String get goalConfigure;

  /// No description provided for @goalConfigureHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha o que acompanhar e em quantos dias da semana.'**
  String get goalConfigureHint;

  /// No description provided for @goalYourPlan.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu plano'**
  String get goalYourPlan;

  /// No description provided for @goalMetrics.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suas metas'**
  String get goalMetrics;

  /// No description provided for @goalPlanSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'O progresso acompanha seus registros e as leituras sincronizadas.'**
  String get goalPlanSummary;

  /// No description provided for @goalStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começar plano'**
  String get goalStart;

  /// No description provided for @goalEdit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rever plano'**
  String get goalEdit;

  /// No description provided for @goalSaveChanges.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar alterações'**
  String get goalSaveChanges;

  /// No description provided for @goalEnd.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encerrar objetivo'**
  String get goalEnd;

  /// No description provided for @goalEndBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'O objetivo sai da lista de ativos. Os seus registros ficam guardados.'**
  String get goalEndBody;

  /// No description provided for @goalWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semana {week}'**
  String goalWeek(int week);

  /// No description provided for @goalWeekProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua semana'**
  String get goalWeekProgress;

  /// No description provided for @goalDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'{days, plural, one{1 dia por semana} other{{days} dias por semana}}'**
  String goalDays(int days);

  /// No description provided for @goalDaysDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count} de {target} dias'**
  String goalDaysDone(int count, int target);

  /// No description provided for @goalPercent.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count}% da semana'**
  String goalPercent(int count);

  /// No description provided for @goalNoData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem dados registrados na semana.'**
  String get goalNoData;

  /// No description provided for @goalNoDataDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem registro'**
  String get goalNoDataDay;

  /// No description provided for @goalTargetReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta cumprida'**
  String get goalTargetReached;

  /// No description provided for @goalTargetMissed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta ainda não cumprida'**
  String get goalTargetMissed;

  /// No description provided for @goalRecord.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar'**
  String get goalRecord;

  /// No description provided for @goalRecordMetric.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar no dia'**
  String get goalRecordMetric;

  /// No description provided for @goalAtLeast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pelo menos {value}'**
  String goalAtLeast(String value);

  /// No description provided for @goalAtMost.
  ///
  /// In pt_BR, this message translates to:
  /// **'Até {value}'**
  String goalAtMost(String value);

  /// No description provided for @goalBy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Até às {time}'**
  String goalBy(String time);

  /// No description provided for @goalLoadError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar seus objetivos.'**
  String get goalLoadError;

  /// No description provided for @goalSaveError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar o objetivo. Tente de novo.'**
  String get goalSaveError;

  /// No description provided for @goalPickLimit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha até quatro metas.'**
  String get goalPickLimit;

  /// No description provided for @goalSleepName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sono & Recuperação'**
  String get goalSleepName;

  /// No description provided for @goalSleepHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormir melhor e acordar recuperado'**
  String get goalSleepHint;

  /// No description provided for @goalMoveName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Movimento'**
  String get goalMoveName;

  /// No description provided for @goalMoveHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mais fôlego, força e constância'**
  String get goalMoveHint;

  /// No description provided for @goalMetabolismName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metabolismo'**
  String get goalMetabolismName;

  /// No description provided for @goalMetabolismHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acompanhar peso e movimento'**
  String get goalMetabolismHint;

  /// No description provided for @goalMindName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mente & Equilíbrio'**
  String get goalMindName;

  /// No description provided for @goalMindHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menos estresse, mais foco'**
  String get goalMindHint;

  /// No description provided for @goalGlpName.
  ///
  /// In pt_BR, this message translates to:
  /// **'GLP-1'**
  String get goalGlpName;

  /// No description provided for @goalGlpHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acompanhar registros durante o tratamento'**
  String get goalGlpHint;

  /// No description provided for @goalCycleName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ciclo & Hormônios'**
  String get goalCycleName;

  /// No description provided for @goalCycleHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entender o ciclo e os sintomas'**
  String get goalCycleHint;

  /// No description provided for @goalCustomName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar o meu'**
  String get goalCustomName;

  /// No description provided for @goalCustomHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você escolhe o que acompanhar'**
  String get goalCustomHint;

  /// No description provided for @goalNutritionName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nutrição'**
  String get goalNutritionName;

  /// No description provided for @goalNutritionHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Um plano de alimentação do seu jeito'**
  String get goalNutritionHint;

  /// No description provided for @goalNutritionTargetsNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se você já tem metas de calorias ou proteína, informe seus valores ao editar o plano. O Metabolismo usará essas metas.'**
  String get goalNutritionTargetsNote;

  /// No description provided for @goalTrainingName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino'**
  String get goalTrainingName;

  /// No description provided for @goalTrainingHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos ajustados à sua rotina'**
  String get goalTrainingHint;

  /// No description provided for @goalMetricSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Horas de sono'**
  String get goalMetricSleep;

  /// No description provided for @goalMetricBedtime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hora de deitar'**
  String get goalMetricBedtime;

  /// No description provided for @goalMetricRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação'**
  String get goalMetricRecovery;

  /// No description provided for @goalMetricSteps.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passos'**
  String get goalMetricSteps;

  /// No description provided for @goalMetricActive.
  ///
  /// In pt_BR, this message translates to:
  /// **'Minutos ativos'**
  String get goalMetricActive;

  /// No description provided for @goalMetricWeight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Peso'**
  String get goalMetricWeight;

  /// No description provided for @goalMetricStress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estresse'**
  String get goalMetricStress;

  /// No description provided for @goalMetricPauses.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausas para respirar'**
  String get goalMetricPauses;

  /// No description provided for @goalMetricDose.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro de dose'**
  String get goalMetricDose;

  /// No description provided for @goalMetricCycle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registros do ciclo'**
  String get goalMetricCycle;

  /// No description provided for @goalMetricWater.
  ///
  /// In pt_BR, this message translates to:
  /// **'Água'**
  String get goalMetricWater;

  /// No description provided for @goalMetricMeals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refeições'**
  String get goalMetricMeals;

  /// No description provided for @goalMetricWorkouts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos'**
  String get goalMetricWorkouts;

  /// No description provided for @helpSearch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar entre {count} dúvidas'**
  String helpSearch(int count);

  /// No description provided for @helpAll.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todas'**
  String get helpAll;

  /// No description provided for @helpPopular.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mais buscadas'**
  String get helpPopular;

  /// No description provided for @helpResults.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, one{1 resposta} other{{count} respostas}}'**
  String helpResults(int count);

  /// No description provided for @helpNoResults.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nada encontrado para “{query}”. Tente outra palavra ou fale com o suporte.'**
  String helpNoResults(String query);

  /// No description provided for @helpLoadError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar a ajuda.'**
  String get helpLoadError;

  /// No description provided for @helpHelpful.
  ///
  /// In pt_BR, this message translates to:
  /// **'Isso ajudou?'**
  String get helpHelpful;

  /// No description provided for @helpYes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sim'**
  String get helpYes;

  /// No description provided for @helpNo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não'**
  String get helpNo;

  /// No description provided for @helpThanks.
  ///
  /// In pt_BR, this message translates to:
  /// **'Obrigado pela resposta.'**
  String get helpThanks;

  /// No description provided for @helpTalk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falar com a gente'**
  String get helpTalk;

  /// No description provided for @helpSupport.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falar com o suporte'**
  String get helpSupport;

  /// No description provided for @helpAtlasIntro.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conte ao Atlas o que aconteceu. Ele pode ajudar com os seus números, a pulseira e o app.'**
  String get helpAtlasIntro;

  /// No description provided for @helpAskAtlas.
  ///
  /// In pt_BR, this message translates to:
  /// **'Perguntar ao Atlas'**
  String get helpAskAtlas;

  /// No description provided for @helpSupportPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Preciso de ajuda com o app ou a pulseira BYND. Pergunte o que aconteceu para me ajudar.'**
  String get helpSupportPrompt;

  /// No description provided for @helpOpen.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrir {feature}'**
  String helpOpen(String feature);

  /// No description provided for @stepsTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passos'**
  String get stepsTitle;

  /// No description provided for @stepsUnit.
  ///
  /// In pt_BR, this message translates to:
  /// **'passos'**
  String get stepsUnit;

  /// No description provided for @stepsOnGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Na meta'**
  String get stepsOnGoal;

  /// No description provided for @stepsMetGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de {goal} passos batida.'**
  String stepsMetGoal(String goal);

  /// No description provided for @stepsGoalProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'{percent}% da meta de {goal} passos.'**
  String stepsGoalProgress(int percent, String goal);

  /// No description provided for @stepsGoalRemaining.
  ///
  /// In pt_BR, this message translates to:
  /// **'{percent}% da meta de {goal} passos. Faltam {remaining}.'**
  String stepsGoalRemaining(int percent, String goal, String remaining);

  /// No description provided for @stepsTodayTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Até agora você deu {count} passos.'**
  String stepsTodayTotal(String count);

  /// No description provided for @stepsDayTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Neste dia você deu {count} passos.'**
  String stepsDayTotal(String count);

  /// No description provided for @stepsCountAllDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'A pulseira conta seus passos ao longo do dia.'**
  String get stepsCountAllDay;

  /// No description provided for @stepsDailyAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Média de {average} passos nos {days} dias com dados dos últimos 30 dias.'**
  String stepsDailyAverage(String average, int days);

  /// No description provided for @stepsChart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passos acumulados ao longo do dia'**
  String get stepsChart;

  /// No description provided for @stepsUpToHere.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count} passos até aqui'**
  String stepsUpToHere(String count);

  /// No description provided for @stepsNoInterval.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem leitura neste horário'**
  String get stepsNoInterval;

  /// No description provided for @stepsNoIntervals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há passos por horário para este dia.'**
  String get stepsNoIntervals;

  /// No description provided for @stepsPartialChart.
  ///
  /// In pt_BR, this message translates to:
  /// **'O gráfico mostra os horários já sincronizados pela pulseira.'**
  String get stepsPartialChart;

  /// No description provided for @stepsSyncing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sincronizando passos'**
  String get stepsSyncing;

  /// No description provided for @stepsSyncFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'A sincronização dos passos ficou incompleta. Aproxime a pulseira e tente novamente.'**
  String get stepsSyncFailed;

  /// No description provided for @diaryJourney.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jornada'**
  String get diaryJourney;

  /// No description provided for @diaryJourneyDate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolher data'**
  String get diaryJourneyDate;

  /// No description provided for @diaryJourneyEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum registro nessas datas.'**
  String get diaryJourneyEmpty;

  /// No description provided for @diaryJourneyEarlier.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dias anteriores'**
  String get diaryJourneyEarlier;

  /// No description provided for @readingPremiumRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este artigo requer BYND ONE.'**
  String get readingPremiumRequired;

  /// No description provided for @homeTrip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Viagem'**
  String get homeTrip;

  /// No description provided for @homeViewTrip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver viagem'**
  String get homeViewTrip;

  /// No description provided for @homeTripInDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'{days, plural, one{Em 1 dia} other{Em {days} dias}}'**
  String homeTripInDays(int days);

  /// No description provided for @homeTonightSleepTarget.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo de sono'**
  String get homeTonightSleepTarget;

  /// No description provided for @homeTonightWake.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordar'**
  String get homeTonightWake;

  /// No description provided for @homeTonightChange.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mudar horário'**
  String get homeTonightChange;

  /// No description provided for @homeTonightRemove.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tirar lembrete'**
  String get homeTonightRemove;

  /// No description provided for @homeTonightSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lembrar às {time}'**
  String homeTonightSet(String time);

  /// No description provided for @homeTonightPassed.
  ///
  /// In pt_BR, this message translates to:
  /// **'O horário do lembrete já passou.'**
  String get homeTonightPassed;

  /// No description provided for @homeTonightNoticeError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível alterar o lembrete. Confira as permissões de notificação.'**
  String get homeTonightNoticeError;

  /// No description provided for @homeActivityOtherMovement.
  ///
  /// In pt_BR, this message translates to:
  /// **'Eu estava fazendo outra coisa'**
  String get homeActivityOtherMovement;

  /// No description provided for @homeActivityNotWearing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Eu não estava usando a pulseira'**
  String get homeActivityNotWearing;

  /// No description provided for @homeActivityOtherReason.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outro motivo'**
  String get homeActivityOtherReason;

  /// No description provided for @homeActivityWhatHappened.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que aconteceu?'**
  String get homeActivityWhatHappened;

  /// No description provided for @homeActivityType.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modalidade'**
  String get homeActivityType;

  /// No description provided for @homeActivityEffort.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esforço percebido (opcional)'**
  String get homeActivityEffort;

  /// No description provided for @homeActivityUnrated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem avaliação'**
  String get homeActivityUnrated;

  /// No description provided for @homeActivityDismiss.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descartar'**
  String get homeActivityDismiss;

  /// No description provided for @homeActivityBack.
  ///
  /// In pt_BR, this message translates to:
  /// **'Voltar'**
  String get homeActivityBack;

  /// No description provided for @homeActivityDidNotExercise.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não fiz atividade'**
  String get homeActivityDidNotExercise;

  /// No description provided for @exerciseDetailCountAs.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conta como'**
  String get exerciseDetailCountAs;

  /// No description provided for @exerciseDetailSeconds.
  ///
  /// In pt_BR, this message translates to:
  /// **'segundos'**
  String get exerciseDetailSeconds;

  /// No description provided for @exerciseDetailMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'minutos'**
  String get exerciseDetailMinutes;

  /// No description provided for @exerciseDetailRepsBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'repetições (peso do corpo)'**
  String get exerciseDetailRepsBody;

  /// No description provided for @exerciseDetailRepsWeight.
  ///
  /// In pt_BR, this message translates to:
  /// **'repetições × carga'**
  String get exerciseDetailRepsWeight;

  /// No description provided for @exerciseDetailTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exercício'**
  String get exerciseDetailTitle;

  /// No description provided for @exerciseDetailHow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como fazer: {name}'**
  String exerciseDetailHow(String name);

  /// No description provided for @exerciseDetailMark.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcar para adicionar'**
  String get exerciseDetailMark;

  /// No description provided for @exerciseDetailMuscles.
  ///
  /// In pt_BR, this message translates to:
  /// **'Músculos'**
  String get exerciseDetailMuscles;

  /// No description provided for @exerciseDetailEquipment.
  ///
  /// In pt_BR, this message translates to:
  /// **'Equipamento'**
  String get exerciseDetailEquipment;

  /// No description provided for @exerciseDetailGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'Grupo'**
  String get exerciseDetailGroup;

  /// No description provided for @exerciseDetailLevel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nível'**
  String get exerciseDetailLevel;

  /// No description provided for @exerciseDetailAnimation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Animação: {name}'**
  String exerciseDetailAnimation(String name);

  /// No description provided for @exerciseDetailNoAnimation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Animação não disponível para este exercício.'**
  String get exerciseDetailNoAnimation;

  /// No description provided for @exerciseConfirmEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirmar'**
  String get exerciseConfirmEmpty;

  /// No description provided for @exerciseSelectorTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Selecionar exercícios'**
  String get exerciseSelectorTitle;

  /// No description provided for @exerciseSearch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar exercício ou músculo'**
  String get exerciseSearch;

  /// No description provided for @exerciseAll.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todos'**
  String get exerciseAll;

  /// No description provided for @exerciseMark.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marque os exercícios'**
  String get exerciseMark;

  /// No description provided for @exerciseAdd.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar ({count})'**
  String exerciseAdd(int count);

  /// No description provided for @exerciseCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count} exercícios'**
  String exerciseCount(int count);

  /// No description provided for @exerciseEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum exercício encontrado.'**
  String get exerciseEmpty;

  /// No description provided for @exerciseLoadError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar os exercícios.'**
  String get exerciseLoadError;

  /// No description provided for @exerciseRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get exerciseRetry;

  /// No description provided for @exerciseSelectedCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count} exercícios selecionados · demonstração'**
  String exerciseSelectedCount(int count);

  /// No description provided for @exerciseDraftNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Prévia local · ainda não é possível salvar o treino'**
  String get exerciseDraftNote;

  /// No description provided for @exerciseAddMore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar exercício'**
  String get exerciseAddMore;

  /// No description provided for @workoutLocalNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alguns treinos estão salvos apenas neste dispositivo · não sincronizados'**
  String get workoutLocalNote;

  /// No description provided for @workoutDefaultsNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Valores iniciais de exemplo'**
  String get workoutDefaultsNote;

  /// No description provided for @workoutSaveError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar neste dispositivo. Tente novamente.'**
  String get workoutSaveError;

  /// No description provided for @workoutLoadError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar os treinos locais.'**
  String get workoutLoadError;

  /// No description provided for @workoutReplaceExercise.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trocar exercício'**
  String get workoutReplaceExercise;

  /// No description provided for @workoutCloseSets.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar séries'**
  String get workoutCloseSets;

  /// No description provided for @workoutEditSets.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editar séries'**
  String get workoutEditSets;

  /// No description provided for @workoutShowExercise.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver como fazer'**
  String get workoutShowExercise;

  /// No description provided for @workoutRemoveExercise.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remover'**
  String get workoutRemoveExercise;

  /// No description provided for @workoutDuplicateExercise.
  ///
  /// In pt_BR, this message translates to:
  /// **'Duplicar'**
  String get workoutDuplicateExercise;

  /// No description provided for @workoutRemoveSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remover série'**
  String get workoutRemoveSet;

  /// No description provided for @workoutAddSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar série'**
  String get workoutAddSet;

  /// No description provided for @workoutSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Série'**
  String get workoutSet;

  /// No description provided for @workoutAmount.
  ///
  /// In pt_BR, this message translates to:
  /// **'Repetições / tempo'**
  String get workoutAmount;

  /// No description provided for @workoutWeightKg.
  ///
  /// In pt_BR, this message translates to:
  /// **'Peso (kg)'**
  String get workoutWeightKg;

  /// No description provided for @workoutDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Concluir'**
  String get workoutDone;

  /// No description provided for @workoutCancel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cancelar'**
  String get workoutCancel;

  /// No description provided for @workoutInvalidSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe valores válidos.'**
  String get workoutInvalidSet;

  /// No description provided for @workoutPlanPreview.
  ///
  /// In pt_BR, this message translates to:
  /// **'Plano local · atividade ainda não iniciada'**
  String get workoutPlanPreview;

  /// No description provided for @workoutExercisesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'EXERCÍCIOS'**
  String get workoutExercisesLabel;

  /// No description provided for @workoutReorder.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reordenar exercícios'**
  String get workoutReorder;

  /// No description provided for @workoutMoveUp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mover para cima'**
  String get workoutMoveUp;

  /// No description provided for @workoutMoveDown.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mover para baixo'**
  String get workoutMoveDown;

  /// No description provided for @workoutSuggestedName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino de {group}'**
  String workoutSuggestedName(String group);

  /// No description provided for @workoutMenuEdit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editar'**
  String get workoutMenuEdit;

  /// No description provided for @workoutMenuDelete.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar'**
  String get workoutMenuDelete;

  /// No description provided for @workoutDeleteTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar treino?'**
  String get workoutDeleteTitle;

  /// No description provided for @workoutDeleteMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'“{name}” sai dos seus treinos salvos. Os treinos que você já fez com ele continuam no histórico.'**
  String workoutDeleteMessage(String name);

  /// No description provided for @workoutActionError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível atualizar os treinos locais.'**
  String get workoutActionError;

  /// No description provided for @workoutBuilderTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Montar treino'**
  String get workoutBuilderTitle;

  /// No description provided for @workoutBuilderWeight.
  ///
  /// In pt_BR, this message translates to:
  /// **'kg levantados'**
  String get workoutBuilderWeight;

  /// No description provided for @workoutBuilderEmptyCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'0 EXERCÍCIOS · 0 SÉRIES'**
  String get workoutBuilderEmptyCount;

  /// No description provided for @workoutBuilderName.
  ///
  /// In pt_BR, this message translates to:
  /// **'NOME DO TREINO'**
  String get workoutBuilderName;

  /// No description provided for @workoutBuilderNameHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino de força'**
  String get workoutBuilderNameHint;

  /// No description provided for @workoutBuilderEmptyTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Monte o seu treino'**
  String get workoutBuilderEmptyTitle;

  /// No description provided for @workoutBuilderEmptyHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Toque no + e escolha entre 218 exercícios.'**
  String get workoutBuilderEmptyHint;

  /// No description provided for @workoutBuilderAdd.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar exercícios'**
  String get workoutBuilderAdd;

  /// No description provided for @workoutBuilderUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'O catálogo de exercícios ainda não está conectado.'**
  String get workoutBuilderUnavailable;

  /// No description provided for @workoutBuilderStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começar'**
  String get workoutBuilderStart;

  /// No description provided for @strengthDemoNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modelos de demonstração · não são treinos salvos'**
  String get strengthDemoNote;

  /// No description provided for @workoutLoadMore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregar mais treinos'**
  String get workoutLoadMore;

  /// No description provided for @strengthDemoUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os modelos e o editor ainda não estão conectados.'**
  String get strengthDemoUnavailable;

  /// No description provided for @strengthExerciseCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'{exercises, plural, =1{1 exercício} other{{exercises} exercícios}} · {sets, plural, =1{1 série} other{{sets} séries}}'**
  String strengthExerciseCount(int exercises, int sets);

  /// No description provided for @strengthCreateHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'escolher exercícios, séries e carga'**
  String get strengthCreateHint;

  /// No description provided for @strengthOptions.
  ///
  /// In pt_BR, this message translates to:
  /// **'Opções de {name}'**
  String strengthOptions(String name);

  /// No description provided for @activityRegistrationPreview.
  ///
  /// In pt_BR, this message translates to:
  /// **'Prévia · dados simulados · não salvo'**
  String get activityRegistrationPreview;

  /// No description provided for @activityDetailHighIntensity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alta intensidade'**
  String get activityDetailHighIntensity;

  /// No description provided for @activityDetailEffortPeaks.
  ///
  /// In pt_BR, this message translates to:
  /// **'Picos de esforço'**
  String get activityDetailEffortPeaks;

  /// No description provided for @activityDetailLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga da atividade'**
  String get activityDetailLoad;

  /// No description provided for @activityDetailStrengthVolume.
  ///
  /// In pt_BR, this message translates to:
  /// **'Volume de carga'**
  String get activityDetailStrengthVolume;

  /// No description provided for @activityDetailEffortShort.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esforço'**
  String get activityDetailEffortShort;

  /// No description provided for @registrationTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar atividade'**
  String get registrationTitle;

  /// No description provided for @registrationModality.
  ///
  /// In pt_BR, this message translates to:
  /// **'MODALIDADE'**
  String get registrationModality;

  /// No description provided for @registrationChange.
  ///
  /// In pt_BR, this message translates to:
  /// **'tocar para trocar'**
  String get registrationChange;

  /// No description provided for @registrationWhen.
  ///
  /// In pt_BR, this message translates to:
  /// **'QUANDO'**
  String get registrationWhen;

  /// No description provided for @registrationOtherDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outro dia'**
  String get registrationOtherDay;

  /// No description provided for @registrationStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começou às'**
  String get registrationStart;

  /// No description provided for @registrationDuration.
  ///
  /// In pt_BR, this message translates to:
  /// **'Duração'**
  String get registrationDuration;

  /// No description provided for @registrationEffort.
  ///
  /// In pt_BR, this message translates to:
  /// **'ESFORÇO QUE VOCÊ SENTIU'**
  String get registrationEffort;

  /// No description provided for @registrationOfTen.
  ///
  /// In pt_BR, this message translates to:
  /// **'de 10'**
  String get registrationOfTen;

  /// No description provided for @registrationEstimated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga estimada'**
  String get registrationEstimated;

  /// No description provided for @registrationVeryLight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito leve'**
  String get registrationVeryLight;

  /// No description provided for @registrationUseSavedWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usar um treino salvo'**
  String get registrationUseSavedWorkout;

  /// No description provided for @registrationSets.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, one{1 série} other{{count} séries}}'**
  String registrationSets(int count);

  /// No description provided for @registrationSave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar'**
  String get registrationSave;

  /// No description provided for @registrationUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Demonstração: o registro de atividades ainda não está conectado.'**
  String get registrationUnavailable;

  /// No description provided for @registrationOverlap.
  ///
  /// In pt_BR, this message translates to:
  /// **'Já existe outra atividade nesse horário.'**
  String get registrationOverlap;

  /// No description provided for @registrationConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirme a duração e o esforço para salvar.'**
  String get registrationConfirm;

  /// No description provided for @registrationVolume.
  ///
  /// In pt_BR, this message translates to:
  /// **'kg de peso levantado'**
  String get registrationVolume;

  /// No description provided for @registrationInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'A atividade não pode terminar no futuro ou depois da meia-noite.'**
  String get registrationInvalid;

  /// No description provided for @registrationDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Concluído'**
  String get registrationDone;

  /// No description provided for @registrationHigh.
  ///
  /// In pt_BR, this message translates to:
  /// **'ALTA'**
  String get registrationHigh;

  /// No description provided for @registrationModerate.
  ///
  /// In pt_BR, this message translates to:
  /// **'MODERADA'**
  String get registrationModerate;

  /// No description provided for @registrationLight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leve'**
  String get registrationLight;

  /// No description provided for @registrationStrong.
  ///
  /// In pt_BR, this message translates to:
  /// **'Forte'**
  String get registrationStrong;

  /// No description provided for @registrationMaximum.
  ///
  /// In pt_BR, this message translates to:
  /// **'Máximo'**
  String get registrationMaximum;

  /// No description provided for @registrationShortPhrases.
  ///
  /// In pt_BR, this message translates to:
  /// **'frases curtas'**
  String get registrationShortPhrases;

  /// No description provided for @registrationEffortDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esforço de 1 a 10'**
  String get registrationEffortDescription;

  /// No description provided for @language.
  ///
  /// In pt_BR, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @chooseLanguage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha o idioma'**
  String get chooseLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In pt_BR, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languagePortugueseBrazil.
  ///
  /// In pt_BR, this message translates to:
  /// **'Português (Brasil)'**
  String get languagePortugueseBrazil;

  /// No description provided for @languagePreferenceNotSaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Idioma alterado nesta sessão, mas não foi possível salvar a preferência.'**
  String get languagePreferenceNotSaved;

  /// No description provided for @menu.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @youGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'VOCÊ'**
  String get youGroup;

  /// No description provided for @appGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'APP'**
  String get appGroup;

  /// No description provided for @settings.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ajustes'**
  String get settings;

  /// No description provided for @languageMenu.
  ///
  /// In pt_BR, this message translates to:
  /// **'Idioma'**
  String get languageMenu;

  /// No description provided for @integrations.
  ///
  /// In pt_BR, this message translates to:
  /// **'Integrações'**
  String get integrations;

  /// No description provided for @privacy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Privacidade'**
  String get privacy;

  /// No description provided for @help.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ajuda'**
  String get help;

  /// No description provided for @signOut.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sair'**
  String get signOut;

  /// No description provided for @deviceConnected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conectada · há 5 min'**
  String get deviceConnected;

  /// No description provided for @diary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Diário'**
  String get diary;

  /// No description provided for @journey.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jornada'**
  String get journey;

  /// No description provided for @activities.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atividades'**
  String get activities;

  /// No description provided for @community.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comunidade'**
  String get community;

  /// No description provided for @goals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Objetivos'**
  String get goals;

  /// No description provided for @today.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hoje'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ontem'**
  String get yesterday;

  /// No description provided for @atlas.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atlas'**
  String get atlas;

  /// No description provided for @health.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saúde'**
  String get health;

  /// No description provided for @quickActions.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ações rápidas'**
  String get quickActions;

  /// No description provided for @loading.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregando'**
  String get loading;

  /// No description provided for @close.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar'**
  String get close;

  /// No description provided for @back.
  ///
  /// In pt_BR, this message translates to:
  /// **'Voltar'**
  String get back;

  /// No description provided for @history.
  ///
  /// In pt_BR, this message translates to:
  /// **'Histórico'**
  String get history;

  /// No description provided for @historyNormalStatus.
  ///
  /// In pt_BR, this message translates to:
  /// **'DENTRO DO SEU NORMAL'**
  String get historyNormalStatus;

  /// No description provided for @historyAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'sua média'**
  String get historyAverage;

  /// No description provided for @historyNormalRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal 35–58'**
  String get historyNormalRange;

  /// No description provided for @historySevenDayAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'média de 7 dias'**
  String get historySevenDayAverage;

  /// No description provided for @historyDemoMonth.
  ///
  /// In pt_BR, this message translates to:
  /// **'nov'**
  String get historyDemoMonth;

  /// No description provided for @historyDemoSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, one{{count} atividade} other{{count} atividades}} · {minutes} min no total'**
  String historyDemoSummary(int count, int minutes);

  /// No description provided for @historyDemoTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'hoje 07:50'**
  String get historyDemoTime;

  /// No description provided for @activityDetailDemoSource.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exemplo · dados ilustrativos'**
  String get activityDetailDemoSource;

  /// No description provided for @activityDetailTimeTo.
  ///
  /// In pt_BR, this message translates to:
  /// **'a'**
  String get activityDetailTimeTo;

  /// No description provided for @activityDetailDuration.
  ///
  /// In pt_BR, this message translates to:
  /// **'Duração'**
  String get activityDetailDuration;

  /// No description provided for @activityDetailCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calorias'**
  String get activityDetailCalories;

  /// No description provided for @activityDetailAverageHeartRate.
  ///
  /// In pt_BR, this message translates to:
  /// **'FC média'**
  String get activityDetailAverageHeartRate;

  /// No description provided for @activityDetailMaximumHeartRate.
  ///
  /// In pt_BR, this message translates to:
  /// **'FC máxima'**
  String get activityDetailMaximumHeartRate;

  /// No description provided for @activityDetailHeartZones.
  ///
  /// In pt_BR, this message translates to:
  /// **'Zonas da FC'**
  String get activityDetailHeartZones;

  /// No description provided for @activityDetailZoneMost.
  ///
  /// In pt_BR, this message translates to:
  /// **'mais tempo na zona {zone}'**
  String activityDetailZoneMost(int zone);

  /// No description provided for @activityDetailZone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Zona'**
  String get activityDetailZone;

  /// No description provided for @activityDetailZoneRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'repouso'**
  String get activityDetailZoneRest;

  /// No description provided for @activityDetailZoneVeryLight.
  ///
  /// In pt_BR, this message translates to:
  /// **'muito leve'**
  String get activityDetailZoneVeryLight;

  /// No description provided for @activityDetailZoneLight.
  ///
  /// In pt_BR, this message translates to:
  /// **'leve'**
  String get activityDetailZoneLight;

  /// No description provided for @activityDetailZoneModerate.
  ///
  /// In pt_BR, this message translates to:
  /// **'moderada'**
  String get activityDetailZoneModerate;

  /// No description provided for @activityDetailZoneHard.
  ///
  /// In pt_BR, this message translates to:
  /// **'intensa'**
  String get activityDetailZoneHard;

  /// No description provided for @activityDetailZoneMaximum.
  ///
  /// In pt_BR, this message translates to:
  /// **'máxima'**
  String get activityDetailZoneMaximum;

  /// No description provided for @activityDetailMin.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mín'**
  String get activityDetailMin;

  /// No description provided for @activityDetailMax.
  ///
  /// In pt_BR, this message translates to:
  /// **'Máx'**
  String get activityDetailMax;

  /// No description provided for @activityDetailOptions.
  ///
  /// In pt_BR, this message translates to:
  /// **'Opções'**
  String get activityDetailOptions;

  /// No description provided for @activityDetailShare.
  ///
  /// In pt_BR, this message translates to:
  /// **'Compartilhar'**
  String get activityDetailShare;

  /// No description provided for @activityDetailEdit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editar horário e duração'**
  String get activityDetailEdit;

  /// No description provided for @activityDetailEditExercises.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editar exercícios'**
  String get activityDetailEditExercises;

  /// No description provided for @activityDetailSaveAsWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar como treino'**
  String get activityDetailSaveAsWorkout;

  /// No description provided for @activityDetailDeleteRealConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar atividade?'**
  String get activityDetailDeleteRealConfirm;

  /// No description provided for @activityDetailDeleteRealMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta atividade será removida deste dispositivo. Isso não pode ser desfeito.'**
  String get activityDetailDeleteRealMessage;

  /// No description provided for @activityDetailDeleteContextMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'{name} de {date}, {time}, sai das suas atividades. Isso não volta.'**
  String activityDetailDeleteContextMessage(
    String name,
    String date,
    String time,
  );

  /// No description provided for @activityDetailDeleteShort.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar'**
  String get activityDetailDeleteShort;

  /// No description provided for @activityEditTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editar atividade'**
  String get activityEditTitle;

  /// No description provided for @activityEditTypeHelp.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você fez?'**
  String get activityEditTypeHelp;

  /// No description provided for @activityEditInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira a data, o horário e a duração. A atividade não pode terminar no futuro.'**
  String get activityEditInvalid;

  /// No description provided for @activityDetailCompletedExercise.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exercícios concluídos não podem ser removidos deste registro.'**
  String get activityDetailCompletedExercise;

  /// No description provided for @activityDetailWorkoutSaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino salvo neste dispositivo.'**
  String get activityDetailWorkoutSaved;

  /// No description provided for @activityDetailWorkoutSynced.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino sincronizado com sua conta.'**
  String get activityDetailWorkoutSynced;

  /// No description provided for @activityDetailWorkoutExists.
  ///
  /// In pt_BR, this message translates to:
  /// **'Já existe um treino com este nome.'**
  String get activityDetailWorkoutExists;

  /// No description provided for @activityDetailCreateAnother.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar outro'**
  String get activityDetailCreateAnother;

  /// No description provided for @activityDetailReplaceWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Substituir'**
  String get activityDetailReplaceWorkout;

  /// No description provided for @activityDetailDelete.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar atividade'**
  String get activityDetailDelete;

  /// No description provided for @activityDetailStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Horário de início (HH:mm)'**
  String get activityDetailStart;

  /// No description provided for @activityDetailSave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar'**
  String get activityDetailSave;

  /// No description provided for @activityDetailCancel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cancelar'**
  String get activityDetailCancel;

  /// No description provided for @activityDetailInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe um horário válido e uma duração de 1 a 720 minutos.'**
  String get activityDetailInvalid;

  /// No description provided for @activityDetailDemoOnly.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apenas demonstração · alterações duram até você sair desta página.'**
  String get activityDetailDemoOnly;

  /// No description provided for @activityDetailCopied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Resumo de exemplo copiado.'**
  String get activityDetailCopied;

  /// No description provided for @activityDetailCopyFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível copiar o resumo de exemplo.'**
  String get activityDetailCopyFailed;

  /// No description provided for @activityDetailDeleteConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar este exemplo?'**
  String get activityDetailDeleteConfirm;

  /// No description provided for @quickActionsHeading.
  ///
  /// In pt_BR, this message translates to:
  /// **'AÇÕES RÁPIDAS'**
  String get quickActionsHeading;

  /// No description provided for @quickActionsSuggestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para esta manhã, a BYND sugere 15 minutos de sol antes do trabalho.'**
  String get quickActionsSuggestion;

  /// No description provided for @quickActionsSuggestionAfternoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para esta tarde, a BYND sugere uma pausa para respirar.'**
  String get quickActionsSuggestionAfternoon;

  /// No description provided for @quickActionsSuggestionEvening.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para esta noite, a BYND sugere respirar antes de dormir.'**
  String get quickActionsSuggestionEvening;

  /// No description provided for @breatheFiveMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Respirar\n5 min'**
  String get breatheFiveMinutes;

  /// No description provided for @logMeal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar\nrefeição'**
  String get logMeal;

  /// No description provided for @startActivity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Iniciar\natividade'**
  String get startActivity;

  /// No description provided for @reviewDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como foi\no dia'**
  String get reviewDay;

  /// No description provided for @planTrip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Planejar\nviagem'**
  String get planTrip;

  /// No description provided for @logActivity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar\natividade'**
  String get logActivity;

  /// No description provided for @doEcg.
  ///
  /// In pt_BR, this message translates to:
  /// **'Medir\npulso'**
  String get doEcg;

  /// No description provided for @comingSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'{feature}: em breve.'**
  String comingSoon(Object feature);

  /// No description provided for @activityRegisterComingSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro de atividade: em breve.'**
  String get activityRegisterComingSoon;

  /// No description provided for @sectionComingSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta seção estará disponível em breve.'**
  String get sectionComingSoon;

  /// No description provided for @activityHistoryComingSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Histórico de atividades: em breve.'**
  String get activityHistoryComingSoon;

  /// No description provided for @activityUnavailableHeading.
  ///
  /// In pt_BR, this message translates to:
  /// **'DADOS INDISPONÍVEIS'**
  String get activityUnavailableHeading;

  /// No description provided for @activityUnavailableTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus dados de atividade aparecerão aqui.'**
  String get activityUnavailableTitle;

  /// No description provided for @activityUnavailableDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'A integração de dados e o cálculo da carga ainda não estão disponíveis.'**
  String get activityUnavailableDescription;

  /// No description provided for @activityTargetStatus.
  ///
  /// In pt_BR, this message translates to:
  /// **'ABAIXO DO ALVO'**
  String get activityTargetStatus;

  /// No description provided for @activityTargetTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falta pouco para o alvo.'**
  String get activityTargetTitle;

  /// No description provided for @activityTargetDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hoje: musculação, 35 min, carga 28. Com recuperação em 57, a meta do dia é 35–55: faltam 7. Uma caminhada leve de 20 a 30 minutos deve completar a meta. Estimativa de recuperação para amanhã: perto de 66.'**
  String get activityTargetDescription;

  /// No description provided for @activityMetricActiveCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calorias ativas'**
  String get activityMetricActiveCalories;

  /// No description provided for @activityCaloriesBelow.
  ///
  /// In pt_BR, this message translates to:
  /// **'ABAIXO DO HABITUAL'**
  String get activityCaloriesBelow;

  /// No description provided for @activityCaloriesAbove.
  ///
  /// In pt_BR, this message translates to:
  /// **'ACIMA DO HABITUAL'**
  String get activityCaloriesAbove;

  /// No description provided for @activityCaloriesNormal.
  ///
  /// In pt_BR, this message translates to:
  /// **'NORMAL'**
  String get activityCaloriesNormal;

  /// No description provided for @activityCaloriesAnalysisTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você gastou {total} kcal em atividades neste dia.'**
  String activityCaloriesAnalysisTotal(int total);

  /// No description provided for @activityCaloriesAnalysisRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você gastou {total} kcal em atividades neste dia. Em dias anteriores completos, sua faixa habitual foi de {low} a {high} kcal.'**
  String activityCaloriesAnalysisRange(int total, int low, int high);

  /// No description provided for @activityCaloriesWorkoutNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os treinos com calorias registradas somaram {calories} kcal. Esse valor pode já estar incluído no total diário.'**
  String activityCaloriesWorkoutNote(int calories);

  /// No description provided for @activityCaloriesFullDayRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'Faixa pessoal de dias completos: {low}–{high} kcal'**
  String activityCaloriesFullDayRange(int low, int high);

  /// No description provided for @activityCaloriesCardRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal {low}–{high} kcal'**
  String activityCaloriesCardRange(String low, String high);

  /// No description provided for @activityCaloriesShowMore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar mais'**
  String get activityCaloriesShowMore;

  /// No description provided for @activityCaloriesShowLess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar menos'**
  String get activityCaloriesShowLess;

  /// No description provided for @activityCaloriesPartial.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alguns dados não puderam ser carregados.'**
  String get activityCaloriesPartial;

  /// No description provided for @activityCaloriesNoChart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há leituras por período suficientes para o gráfico.'**
  String get activityCaloriesNoChart;

  /// No description provided for @activityCaloriesPartialChart.
  ///
  /// In pt_BR, this message translates to:
  /// **'O gráfico mostra apenas intervalos confirmados pelo dispositivo; pode não somar o total do dia.'**
  String get activityCaloriesPartialChart;

  /// No description provided for @activityCaloriesTodayWorkouts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos de hoje'**
  String get activityCaloriesTodayWorkouts;

  /// No description provided for @activityCaloriesDateWorkouts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos de {day}/{month}'**
  String activityCaloriesDateWorkouts(int day, int month);

  /// No description provided for @activityCaloriesTotalMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'{minutes} min no total'**
  String activityCaloriesTotalMinutes(int minutes);

  /// No description provided for @activityMinutesAnalysisGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'{percent}% da meta de {goal} min; faltam {remaining} min. Até agora foram {total} minutos ativos.'**
  String activityMinutesAnalysisGoal(
    int percent,
    int goal,
    int remaining,
    int total,
  );

  /// No description provided for @activityMinutesAnalysisReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você atingiu a meta diária de {goal} min com {total} minutos ativos.'**
  String activityMinutesAnalysisReached(int goal, int total);

  /// No description provided for @activityMinutesAnalysisNoGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você registrou {total} minutos ativos. Defina uma meta diária para acompanhar o progresso.'**
  String activityMinutesAnalysisNoGoal(int total);

  /// No description provided for @activityMinutesGeneralAdvice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como orientação geral, procure acumular 150 minutos de atividade moderada por semana. A atividade intensa pode contar em dobro para essa recomendação semanal.'**
  String get activityMinutesGeneralAdvice;

  /// No description provided for @activityMinutesChartMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há leituras acumuladas com horário para este dia.'**
  String get activityMinutesChartMissing;

  /// No description provided for @activityMinutesChartPartial.
  ///
  /// In pt_BR, this message translates to:
  /// **'A linha mostra leituras confirmadas de um dispositivo; pode não corresponder ao total diário.'**
  String get activityMinutesChartPartial;

  /// No description provided for @activityMinutesIntensity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Intensidade'**
  String get activityMinutesIntensity;

  /// No description provided for @activityMinutesVigorous.
  ///
  /// In pt_BR, this message translates to:
  /// **'Intenso'**
  String get activityMinutesVigorous;

  /// No description provided for @activityMinutesVigorousHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'corrida, tiros, subida'**
  String get activityMinutesVigorousHint;

  /// No description provided for @activityMinutesModerate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Moderado'**
  String get activityMinutesModerate;

  /// No description provided for @activityMinutesModerateHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'treino em ritmo de conversa'**
  String get activityMinutesModerateHint;

  /// No description provided for @activityMinutesLight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leve'**
  String get activityMinutesLight;

  /// No description provided for @activityMinutesLightHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'andar, tarefas da casa'**
  String get activityMinutesLightHint;

  /// No description provided for @activityMinutesIntensityMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há leituras de intensidade classificadas com segurança neste dia.'**
  String get activityMinutesIntensityMissing;

  /// No description provided for @activityMinutesIntensityPartial.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apenas sessões classificadas explicitamente aparecem aqui. O restante do dia não foi classificado.'**
  String get activityMinutesIntensityPartial;

  /// No description provided for @activityMinutesNoGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta diária indisponível'**
  String get activityMinutesNoGoal;

  /// No description provided for @activityMinutesNoSyncedData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há minutos ativos sincronizados para este dia.'**
  String get activityMinutesNoSyncedData;

  /// No description provided for @activityMinutesAccessRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entre na conta e permita o acesso aos dados de saúde para ver os minutos ativos.'**
  String get activityMinutesAccessRequired;

  /// No description provided for @activityMinutesRemaining.
  ///
  /// In pt_BR, this message translates to:
  /// **'faltam {minutes} min'**
  String activityMinutesRemaining(int minutes);

  /// No description provided for @activityMetricActiveMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Minutos ativos'**
  String get activityMetricActiveMinutes;

  /// No description provided for @activityStepsAnalysisGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'{percent}% da meta de {goal} passos: faltam {remaining}. Até agora você deu {total} passos.'**
  String activityStepsAnalysisGoal(
    int percent,
    String goal,
    String remaining,
    String total,
  );

  /// No description provided for @activityStepsAnalysisReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você atingiu a meta de {goal} passos com {total} passos.'**
  String activityStepsAnalysisReached(String goal, String total);

  /// No description provided for @activityStepsAnalysisNoGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você deu {total} passos. A meta diária está indisponível.'**
  String activityStepsAnalysisNoGoal(String total);

  /// No description provided for @activityStepsComparedAbove.
  ///
  /// In pt_BR, this message translates to:
  /// **'{change}% acima da sua média para este horário (faixa habitual de {low} a {high}).'**
  String activityStepsComparedAbove(int change, String low, String high);

  /// No description provided for @activityStepsComparedBelow.
  ///
  /// In pt_BR, this message translates to:
  /// **'{change}% abaixo da sua média para este horário (faixa habitual de {low} a {high}).'**
  String activityStepsComparedBelow(int change, String low, String high);

  /// No description provided for @activityStepsComparedEqual.
  ///
  /// In pt_BR, this message translates to:
  /// **'Perto da sua média para este horário (faixa habitual de {low} a {high}).'**
  String activityStepsComparedEqual(String low, String high);

  /// No description provided for @activityStepsAnalysisAdvice.
  ///
  /// In pt_BR, this message translates to:
  /// **'O gráfico usa intervalos confirmados de um dispositivo sincronizado. Passos fora desses intervalos não podem ser atribuídos a um horário.'**
  String get activityStepsAnalysisAdvice;

  /// No description provided for @activityStepsAccessRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entre na conta e sincronize seus dados de saúde para ver os passos.'**
  String get activityStepsAccessRequired;

  /// No description provided for @activityStepsWebNoData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há passos sincronizados para este dia. O navegador não lê a pulseira diretamente; conecte-a e sincronize no aplicativo.'**
  String get activityStepsWebNoData;

  /// No description provided for @activityStepsNoSyncedData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há passos sincronizados para este dia.'**
  String get activityStepsNoSyncedData;

  /// No description provided for @activityStepsNoGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta diária de passos indisponível'**
  String get activityStepsNoGoal;

  /// No description provided for @activityStepsChartMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há uma série temporal completa para este dia.'**
  String get activityStepsChartMissing;

  /// No description provided for @activityStepsChartIncomplete.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os intervalos disponíveis não correspondem ao total diário; não é possível exibir um gráfico confiável.'**
  String get activityStepsChartIncomplete;

  /// No description provided for @activityStepsUntilHere.
  ///
  /// In pt_BR, this message translates to:
  /// **'passos até aqui'**
  String get activityStepsUntilHere;

  /// No description provided for @activityMetricSteps.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passos'**
  String get activityMetricSteps;

  /// No description provided for @activityMetricRestingTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo parado'**
  String get activityMetricRestingTime;

  /// No description provided for @activitySedentaryUnit.
  ///
  /// In pt_BR, this message translates to:
  /// **'parado'**
  String get activitySedentaryUnit;

  /// No description provided for @activitySedentaryStable.
  ///
  /// In pt_BR, this message translates to:
  /// **'ESTÁVEL'**
  String get activitySedentaryStable;

  /// No description provided for @activitySedentaryBelow.
  ///
  /// In pt_BR, this message translates to:
  /// **'ABAIXO DO HABITUAL'**
  String get activitySedentaryBelow;

  /// No description provided for @activitySedentaryAbove.
  ///
  /// In pt_BR, this message translates to:
  /// **'ACIMA DO HABITUAL'**
  String get activitySedentaryAbove;

  /// No description provided for @activitySedentaryPeriods.
  ///
  /// In pt_BR, this message translates to:
  /// **'Períodos parados'**
  String get activitySedentaryPeriods;

  /// No description provided for @activitySedentaryPeriodsTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'{value} no total'**
  String activitySedentaryPeriodsTotal(String value);

  /// No description provided for @activitySedentaryLong.
  ///
  /// In pt_BR, this message translates to:
  /// **'longo'**
  String get activitySedentaryLong;

  /// No description provided for @activitySedentaryEndedAt.
  ///
  /// In pt_BR, this message translates to:
  /// **'atividade retomada às {time}'**
  String activitySedentaryEndedAt(String time);

  /// No description provided for @activitySedentaryChartMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem dados confiáveis por intervalo para este dia.'**
  String get activitySedentaryChartMissing;

  /// No description provided for @activitySedentaryPeriodsMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum período parado confirmado para este dia.'**
  String get activitySedentaryPeriodsMissing;

  /// No description provided for @activitySedentaryNoSource.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há uma fonte de estados de atividade confiável. Passos, sono e treinos não permitem calcular o tempo parado.'**
  String get activitySedentaryNoSource;

  /// No description provided for @activitySedentaryAnalysis.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo parado confirmado: {value}. O sono não conta. A faixa habitual é {low}–{high}. Pausas curtas ajudam a interromper períodos longos.'**
  String activitySedentaryAnalysis(String value, String low, String high);

  /// No description provided for @activitySedentaryAnalysisNoRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo parado confirmado: {value}. Ainda não há dias comparáveis suficientes para uma faixa habitual. Pausas curtas ajudam a interromper períodos longos.'**
  String activitySedentaryAnalysisNoRange(String value);

  /// No description provided for @activitySedentaryNormalRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal {low}–{high}'**
  String activitySedentaryNormalRange(String low, String high);

  /// No description provided for @activityMetricAbove25.
  ///
  /// In pt_BR, this message translates to:
  /// **'↑ 25% acima'**
  String get activityMetricAbove25;

  /// No description provided for @activityMetricAbove28.
  ///
  /// In pt_BR, this message translates to:
  /// **'↑ 28% acima'**
  String get activityMetricAbove28;

  /// No description provided for @activityMetricWithinNormal.
  ///
  /// In pt_BR, this message translates to:
  /// **'dentro do normal'**
  String get activityMetricWithinNormal;

  /// No description provided for @activityGoalProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'{percent}% da meta'**
  String activityGoalProgress(int percent);

  /// No description provided for @activityGoalRemaining.
  ///
  /// In pt_BR, this message translates to:
  /// **'faltam {value}'**
  String activityGoalRemaining(String value);

  /// No description provided for @activityGoalReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta cumprida'**
  String get activityGoalReached;

  /// No description provided for @activityMetricDetailHealth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados de saúde sincronizados para este dia.'**
  String get activityMetricDetailHealth;

  /// No description provided for @activityMetricDetailMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há uma fonte confiável disponível para este indicador.'**
  String get activityMetricDetailMissing;

  /// No description provided for @activityLoadBelowRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'ABAIXO DA FAIXA HABITUAL'**
  String get activityLoadBelowRange;

  /// No description provided for @activityLoadAboveRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'ACIMA DA FAIXA HABITUAL'**
  String get activityLoadAboveRange;

  /// No description provided for @activityLoadNoBaseline.
  ///
  /// In pt_BR, this message translates to:
  /// **'FAIXA PESSOAL INDISPONÍVEL'**
  String get activityLoadNoBaseline;

  /// No description provided for @activityMetricNormalCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal 256–383 kcal'**
  String get activityMetricNormalCalories;

  /// No description provided for @activityMetricNormalMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal 35–53 min'**
  String get activityMetricNormalMinutes;

  /// No description provided for @activityMetricNormalSteps.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal 3.904–5.856'**
  String get activityMetricNormalSteps;

  /// No description provided for @activityMetricNormalRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'normal 3h32–5h18'**
  String get activityMetricNormalRest;

  /// No description provided for @activityDemoStrength.
  ///
  /// In pt_BR, this message translates to:
  /// **'Musculação'**
  String get activityDemoStrength;

  /// No description provided for @activityDemoRun.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corrida'**
  String get activityDemoRun;

  /// No description provided for @activityDemoWalk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caminhada'**
  String get activityDemoWalk;

  /// No description provided for @activityDemoSetsAndWeight.
  ///
  /// In pt_BR, this message translates to:
  /// **'séries e peso'**
  String get activityDemoSetsAndWeight;

  /// No description provided for @activityDemoWithGps.
  ///
  /// In pt_BR, this message translates to:
  /// **'com GPS'**
  String get activityDemoWithGps;

  /// No description provided for @activityDemoSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, one{{count} treino} other{{count} treinos}} · {minutes} min no total'**
  String activityDemoSummary(int count, int minutes);

  /// No description provided for @activityDemoLoadLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'carga'**
  String get activityDemoLoadLabel;

  /// No description provided for @activityLoadUnit.
  ///
  /// In pt_BR, this message translates to:
  /// **'carga'**
  String get activityLoadUnit;

  /// No description provided for @activityDemoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados ilustrativos de demonstração · não sincronizados'**
  String get activityDemoLabel;

  /// No description provided for @activityDemoStepsValue.
  ///
  /// In pt_BR, this message translates to:
  /// **'6.240'**
  String get activityDemoStepsValue;

  /// No description provided for @activityDemoRestingTimeValue.
  ///
  /// In pt_BR, this message translates to:
  /// **'4h44'**
  String get activityDemoRestingTimeValue;

  /// No description provided for @dayInNumbers.
  ///
  /// In pt_BR, this message translates to:
  /// **'O dia em números'**
  String get dayInNumbers;

  /// No description provided for @trainingDayNumbers.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu treino em números'**
  String get trainingDayNumbers;

  /// No description provided for @dailyMetricsUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Métricas diárias ainda não integradas.'**
  String get dailyMetricsUnavailable;

  /// No description provided for @modalities.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modalidades'**
  String get modalities;

  /// No description provided for @viewAll.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver todas'**
  String get viewAll;

  /// No description provided for @recentModalitiesUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'As modalidades recentes aparecerão aqui.'**
  String get recentModalitiesUnavailable;

  /// No description provided for @todayActivities.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atividades de hoje'**
  String get todayActivities;

  /// No description provided for @noSyncedActivity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma atividade sincronizada.'**
  String get noSyncedActivity;

  /// No description provided for @todayPlanPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que vamos fazer hoje?'**
  String get todayPlanPrompt;

  /// No description provided for @register.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar'**
  String get register;

  /// No description provided for @startActivityTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Iniciar atividade'**
  String get startActivityTitle;

  /// No description provided for @searchActivities.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar entre {count} modalidades'**
  String searchActivities(Object count);

  /// No description provided for @recent.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recentes'**
  String get recent;

  /// No description provided for @categoryCardio.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cardio'**
  String get categoryCardio;

  /// No description provided for @categoryStrength.
  ///
  /// In pt_BR, this message translates to:
  /// **'Força'**
  String get categoryStrength;

  /// No description provided for @categorySports.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esportes'**
  String get categorySports;

  /// No description provided for @categoryCombat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lutas'**
  String get categoryCombat;

  /// No description provided for @categoryAquatic.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aquáticos'**
  String get categoryAquatic;

  /// No description provided for @categoryMindBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mente e corpo'**
  String get categoryMindBody;

  /// No description provided for @categoryRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação'**
  String get categoryRecovery;

  /// No description provided for @categoryOther.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outros'**
  String get categoryOther;

  /// No description provided for @activityHintHyrox.
  ///
  /// In pt_BR, this message translates to:
  /// **'16 etapas da prova'**
  String get activityHintHyrox;

  /// No description provided for @activityHintRaceStages.
  ///
  /// In pt_BR, this message translates to:
  /// **'5 etapas da prova'**
  String get activityHintRaceStages;

  /// No description provided for @activityHintPoolPace.
  ///
  /// In pt_BR, this message translates to:
  /// **'piscina e ritmo'**
  String get activityHintPoolPace;

  /// No description provided for @activityHintGps.
  ///
  /// In pt_BR, this message translates to:
  /// **'com GPS'**
  String get activityHintGps;

  /// No description provided for @activityHintSetsWeight.
  ///
  /// In pt_BR, this message translates to:
  /// **'séries e peso'**
  String get activityHintSetsWeight;

  /// No description provided for @activityHintRounds.
  ///
  /// In pt_BR, this message translates to:
  /// **'rounds'**
  String get activityHintRounds;

  /// No description provided for @activityHintGameTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'tempo de jogo'**
  String get activityHintGameTime;

  /// No description provided for @activityHintHeartRateNoMovement.
  ///
  /// In pt_BR, this message translates to:
  /// **'coração sem movimento'**
  String get activityHintHeartRateNoMovement;

  /// No description provided for @activityHintBreathingCalm.
  ///
  /// In pt_BR, this message translates to:
  /// **'respiração e calma'**
  String get activityHintBreathingCalm;

  /// No description provided for @activityHintStepsMovement.
  ///
  /// In pt_BR, this message translates to:
  /// **'passos e movimento'**
  String get activityHintStepsMovement;

  /// No description provided for @activityHintIntervals.
  ///
  /// In pt_BR, this message translates to:
  /// **'intervalos'**
  String get activityHintIntervals;

  /// No description provided for @activityHintMachineDistance.
  ///
  /// In pt_BR, this message translates to:
  /// **'distância da máquina'**
  String get activityHintMachineDistance;

  /// No description provided for @activityHintTimeHeartRate.
  ///
  /// In pt_BR, this message translates to:
  /// **'tempo e coração'**
  String get activityHintTimeHeartRate;

  /// No description provided for @noActivityMatches.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma modalidade com “{query}”. Use “Outro”.'**
  String noActivityMatches(Object query);

  /// No description provided for @closeCalendar.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar calendário'**
  String get closeCalendar;

  /// No description provided for @previousMonth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mês anterior'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Próximo mês'**
  String get nextMonth;

  /// No description provided for @goodRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'recuperação boa'**
  String get goodRecovery;

  /// No description provided for @mediumRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'recuperação média'**
  String get mediumRecovery;

  /// No description provided for @lowRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'recuperação baixa'**
  String get lowRecovery;

  /// No description provided for @preparationClose.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar preparação'**
  String get preparationClose;

  /// No description provided for @refreshUpdated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizado'**
  String get refreshUpdated;

  /// No description provided for @refreshTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'às {time}'**
  String refreshTime(String time);

  /// No description provided for @refreshFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível atualizar'**
  String get refreshFailed;

  /// No description provided for @preparationDemoRefreshed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Demonstração atualizada'**
  String get preparationDemoRefreshed;

  /// No description provided for @preparationHeartRateZone.
  ///
  /// In pt_BR, this message translates to:
  /// **'ZONA 0'**
  String get preparationHeartRateZone;

  /// No description provided for @preparationHeartRateRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Repouso · até 92 bpm'**
  String get preparationHeartRateRest;

  /// No description provided for @preparationHeartRateDemo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exemplo · não conectado'**
  String get preparationHeartRateDemo;

  /// No description provided for @preparationHeartRateSemantics.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca de exemplo: 74 batimentos por minuto, zona 0. Não conectada.'**
  String get preparationHeartRateSemantics;

  /// No description provided for @preparationLoadBase.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga sugerida'**
  String get preparationLoadBase;

  /// No description provided for @preparationLoadChosen.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga escolhida'**
  String get preparationLoadChosen;

  /// No description provided for @preparationLoadChosenOff.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga escolhida · desligada'**
  String get preparationLoadChosenOff;

  /// No description provided for @preparationLoadTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga deste treino'**
  String get preparationLoadTitle;

  /// No description provided for @preparationLoadUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem sugestão · ajustar'**
  String get preparationLoadUnavailable;

  /// No description provided for @preparationLoadMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Faltam dados de recuperação ou de treino de hoje. Escolha uma carga ou comece sem meta.'**
  String get preparationLoadMissing;

  /// No description provided for @preparationLoadFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sugestão indisponível'**
  String get preparationLoadFailed;

  /// No description provided for @preparationLoadPlan.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação {score} · Hoje {current} → {projected} · Alvo do dia {low}–{high}. Carga sugerida {goal}.'**
  String preparationLoadPlan(
    Object current,
    Object goal,
    Object high,
    Object low,
    Object projected,
    Object score,
  );

  /// No description provided for @preparationIndoor.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em lugar fechado, o clima de fora quase não pesa.'**
  String get preparationIndoor;

  /// No description provided for @preparationLoadLevel.
  ///
  /// In pt_BR, this message translates to:
  /// **'LEVE'**
  String get preparationLoadLevel;

  /// No description provided for @preparationWeatherOk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Clima ok'**
  String get preparationWeatherOk;

  /// No description provided for @preparationWeatherExample.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em lugar fechado, o clima de fora quase não pesa. Carga sugerida: 24 (leve, fecha o alvo do dia): leva o dia de 28 para cerca de 45.'**
  String get preparationWeatherExample;

  /// No description provided for @preparationDemoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados ilustrativos · não conectados'**
  String get preparationDemoLabel;

  /// No description provided for @preparationLoadExample.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga sugerida · LEVE'**
  String get preparationLoadExample;

  /// No description provided for @preparationLoadOff.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga sugerida · desligada'**
  String get preparationLoadOff;

  /// No description provided for @preparationBatteryExample.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira 82% · demonstração'**
  String get preparationBatteryExample;

  /// No description provided for @watchNotIntegrated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira não integrada'**
  String get watchNotIntegrated;

  /// No description provided for @heartRateBatteryUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca e bateria indisponíveis'**
  String get heartRateBatteryUnavailable;

  /// No description provided for @routeRecording.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar o percurso'**
  String get routeRecording;

  /// No description provided for @gpsUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'GPS indisponível; nenhum percurso será gravado'**
  String get gpsUnavailable;

  /// No description provided for @startActivityButton.
  ///
  /// In pt_BR, this message translates to:
  /// **'Iniciar atividade'**
  String get startActivityButton;

  /// No description provided for @waitingForSensors.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aguardando integração de sensores e sessão'**
  String get waitingForSensors;

  /// No description provided for @weatherUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Clima indisponível'**
  String get weatherUnavailable;

  /// No description provided for @weatherNotIntegrated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Localização e serviço meteorológico não integrados'**
  String get weatherNotIntegrated;

  /// No description provided for @preparationWeatherLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Clima local'**
  String get preparationWeatherLabel;

  /// No description provided for @preparationWeatherFetch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Obter clima local'**
  String get preparationWeatherFetch;

  /// No description provided for @preparationWeatherLoading.
  ///
  /// In pt_BR, this message translates to:
  /// **'Consultando o clima local…'**
  String get preparationWeatherLoading;

  /// No description provided for @preparationWeatherPermission.
  ///
  /// In pt_BR, this message translates to:
  /// **'Permita o acesso à localização para consultar o clima.'**
  String get preparationWeatherPermission;

  /// No description provided for @preparationWeatherRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get preparationWeatherRetry;

  /// No description provided for @preparationWeatherAttribution.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fonte: WeatherAPI.com'**
  String get preparationWeatherAttribution;

  /// No description provided for @preparationWeatherInfo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informações sobre o clima'**
  String get preparationWeatherInfo;

  /// No description provided for @weatherCredit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Weather data: {provider}'**
  String weatherCredit(String provider);

  /// No description provided for @weatherBrief.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apenas informativo · consulte fontes oficiais para sua segurança.'**
  String get weatherBrief;

  /// No description provided for @preparationWeatherDisclaimer.
  ///
  /// In pt_BR, this message translates to:
  /// **'O clima pode variar conforme a hora e o local. Previsões e condições são estimativas para informação geral. Não dependa somente delas para decisões de segurança pessoal, aviação, navegação marítima, emergências ou outras situações críticas. Consulte os serviços meteorológicos oficiais e as autoridades competentes quando a precisão for essencial.'**
  String get preparationWeatherDisclaimer;

  /// No description provided for @preparationWeatherFeelsLike.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sensação de {temperature}°C'**
  String preparationWeatherFeelsLike(int temperature);

  /// No description provided for @preparationWeatherHumidity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Umidade {humidity}%'**
  String preparationWeatherHumidity(int humidity);

  /// No description provided for @suggestedLoadUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga sugerida indisponível'**
  String get suggestedLoadUnavailable;

  /// No description provided for @loadNotIntegrated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados e cálculo da carga ainda não integrados'**
  String get loadNotIntegrated;

  /// No description provided for @howToStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como deseja começar?'**
  String get howToStart;

  /// No description provided for @startWithoutPlan.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começar sem plano'**
  String get startWithoutPlan;

  /// No description provided for @exercisesCanBeAddedLater.
  ///
  /// In pt_BR, this message translates to:
  /// **'os exercícios podem entrar depois'**
  String get exercisesCanBeAddedLater;

  /// No description provided for @yourWorkouts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus treinos'**
  String get yourWorkouts;

  /// No description provided for @savedWorkoutsUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos salvos ainda não disponíveis'**
  String get savedWorkoutsUnavailable;

  /// No description provided for @savedWorkoutsNotConnected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os treinos salvos não estão conectados neste app'**
  String get savedWorkoutsNotConnected;

  /// No description provided for @otherWays.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outras formas'**
  String get otherWays;

  /// No description provided for @buildWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Montar treino novo'**
  String get buildWorkout;

  /// No description provided for @workoutEditorNotIntegrated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editor de exercícios, séries e carga não integrado'**
  String get workoutEditorNotIntegrated;

  /// No description provided for @editProfile.
  ///
  /// In pt_BR, this message translates to:
  /// **'Editar perfil'**
  String get editProfile;

  /// No description provided for @profile.
  ///
  /// In pt_BR, this message translates to:
  /// **'Perfil'**
  String get profile;

  /// No description provided for @profileMembership.
  ///
  /// In pt_BR, this message translates to:
  /// **'Brasília · com a BYND há 2 meses'**
  String get profileMembership;

  /// No description provided for @birthDateValue.
  ///
  /// In pt_BR, this message translates to:
  /// **'17 abr 1992'**
  String get birthDateValue;

  /// No description provided for @profileEditComingSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Edição de perfil em breve.'**
  String get profileEditComingSoon;

  /// No description provided for @age.
  ///
  /// In pt_BR, this message translates to:
  /// **'Idade'**
  String get age;

  /// No description provided for @years.
  ///
  /// In pt_BR, this message translates to:
  /// **'anos'**
  String get years;

  /// No description provided for @height.
  ///
  /// In pt_BR, this message translates to:
  /// **'Altura'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Peso'**
  String get weight;

  /// No description provided for @yourData.
  ///
  /// In pt_BR, this message translates to:
  /// **'SEUS DADOS'**
  String get yourData;

  /// No description provided for @birthDate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Data de nascimento'**
  String get birthDate;

  /// No description provided for @biologicalSex.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sexo biológico'**
  String get biologicalSex;

  /// No description provided for @female.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feminino'**
  String get female;

  /// No description provided for @city.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cidade'**
  String get city;

  /// No description provided for @goal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Objetivo'**
  String get goal;

  /// No description provided for @loseFatKeepMuscle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Perder gordura sem perder massa magra'**
  String get loseFatKeepMuscle;

  /// No description provided for @units.
  ///
  /// In pt_BR, this message translates to:
  /// **'Unidades'**
  String get units;

  /// No description provided for @metric.
  ///
  /// In pt_BR, this message translates to:
  /// **'Métrico'**
  String get metric;

  /// No description provided for @account.
  ///
  /// In pt_BR, this message translates to:
  /// **'CONTA'**
  String get account;

  /// No description provided for @wristband.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira'**
  String get wristband;

  /// No description provided for @wristbandConnectedSince.
  ///
  /// In pt_BR, this message translates to:
  /// **'BYND ONE · conectada desde 9 set 2026'**
  String get wristbandConnectedSince;

  /// No description provided for @connectedDeviceComingSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'{device}: em breve.'**
  String connectedDeviceComingSoon(Object device);

  /// No description provided for @calendarWeekdayMon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seg'**
  String get calendarWeekdayMon;

  /// No description provided for @calendarWeekdayTue.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ter'**
  String get calendarWeekdayTue;

  /// No description provided for @calendarWeekdayWed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Qua'**
  String get calendarWeekdayWed;

  /// No description provided for @calendarWeekdayThu.
  ///
  /// In pt_BR, this message translates to:
  /// **'Qui'**
  String get calendarWeekdayThu;

  /// No description provided for @calendarWeekdayFri.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sex'**
  String get calendarWeekdayFri;

  /// No description provided for @calendarWeekdaySat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sáb'**
  String get calendarWeekdaySat;

  /// No description provided for @calendarWeekdaySun.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dom'**
  String get calendarWeekdaySun;

  /// No description provided for @homeMorning.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bom dia'**
  String get homeMorning;

  /// No description provided for @homeAfternoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Boa tarde'**
  String get homeAfternoon;

  /// No description provided for @homeEvening.
  ///
  /// In pt_BR, this message translates to:
  /// **'Boa noite'**
  String get homeEvening;

  /// No description provided for @homePastGreeting.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como foi o seu dia'**
  String get homePastGreeting;

  /// No description provided for @homeDirection.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver direção completa'**
  String get homeDirection;

  /// No description provided for @homeWhyAndWhatToDo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Por que e o que fazer'**
  String get homeWhyAndWhatToDo;

  /// No description provided for @homeAtlasQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Explique meu resumo da página inicial de {date}, ‘{headline}’. Em que ele se baseia e o que posso fazer? Se não houver dados dessa data, informe isso.'**
  String homeAtlasQuestion(String date, String headline);

  /// No description provided for @homeChallengeDueToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'DESAFIO · ATÉ 10H DE HOJE'**
  String get homeChallengeDueToday;

  /// No description provided for @homeChallengeDueTomorrow.
  ///
  /// In pt_BR, this message translates to:
  /// **'DESAFIO · ATÉ 10H DE AMANHÃ'**
  String get homeChallengeDueTomorrow;

  /// No description provided for @homeChallengeQuestionToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você cumpriu hoje?'**
  String get homeChallengeQuestionToday;

  /// No description provided for @homeChallengeQuestionYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você cumpriu ontem?'**
  String get homeChallengeQuestionYesterday;

  /// No description provided for @homeChallengeAlcoholToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hoje foi sem álcool?'**
  String get homeChallengeAlcoholToday;

  /// No description provided for @homeChallengeAlcoholYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ontem foi sem álcool?'**
  String get homeChallengeAlcoholYesterday;

  /// No description provided for @homeChallengeDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcar como cumprido'**
  String get homeChallengeDone;

  /// No description provided for @homeChallengeMissed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcar como não cumprido'**
  String get homeChallengeMissed;

  /// No description provided for @homeChallengeMarkedMissed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia marcado como não cumprido.'**
  String get homeChallengeMarkedMissed;

  /// No description provided for @homeChallengeSaveError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Tente novamente.'**
  String get homeChallengeSaveError;

  /// No description provided for @homeChallengeProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'{title} · {completed} de {total}'**
  String homeChallengeProgress(String title, int completed, int total);

  /// No description provided for @homeTonight.
  ///
  /// In pt_BR, this message translates to:
  /// **'ESTA NOITE'**
  String get homeTonight;

  /// No description provided for @homePlannedBedtime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Horário planejado para deitar'**
  String get homePlannedBedtime;

  /// No description provided for @homeSignals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus sinais'**
  String get homeSignals;

  /// No description provided for @homeCycle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saúde da mulher'**
  String get homeCycle;

  /// No description provided for @homeCycleTracking.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acompanhar meu ciclo'**
  String get homeCycleTracking;

  /// No description provided for @homeCycleStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Início da menstruação'**
  String get homeCycleStart;

  /// No description provided for @homeCycleRecord.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar início'**
  String get homeCycleRecord;

  /// No description provided for @homeCycleTemperature.
  ///
  /// In pt_BR, this message translates to:
  /// **'Temperatura da pele'**
  String get homeCycleTemperature;

  /// No description provided for @homeCycleTemperatureEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'As variações noturnas aparecem aqui após a sincronização.'**
  String get homeCycleTemperatureEmpty;

  /// No description provided for @homeCycleLogHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registre o primeiro dia de cada menstruação para acompanhar seu histórico.'**
  String get homeCycleLogHint;

  /// No description provided for @homeCycleSaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ciclo atualizado.'**
  String get homeCycleSaved;

  /// No description provided for @homeCycleDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia {day} do ciclo'**
  String homeCycleDay(int day);

  /// No description provided for @homeCycleExpected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Próxima menstruação estimada'**
  String get homeCycleExpected;

  /// No description provided for @homeCycleHistory.
  ///
  /// In pt_BR, this message translates to:
  /// **'Histórico do ciclo'**
  String get homeCycleHistory;

  /// No description provided for @homeTrackTemperature.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acompanhar temperatura'**
  String get homeTrackTemperature;

  /// No description provided for @homeGoalTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para hoje'**
  String get homeGoalTitle;

  /// No description provided for @homeGoalSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de sono'**
  String get homeGoalSleep;

  /// No description provided for @homeGoalBedtime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deitar até {time}'**
  String homeGoalBedtime(String time);

  /// No description provided for @homeGoalBedtimeHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'A pulseira lê quando você dormir.'**
  String get homeGoalBedtimeHint;

  /// No description provided for @homeGoalWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semana {week}'**
  String homeGoalWeek(int week);

  /// No description provided for @homeGoalNoData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ative um plano de sono ou ajuste suas metas para acompanhar o progresso.'**
  String get homeGoalNoData;

  /// No description provided for @homeGoalReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta atingida'**
  String get homeGoalReached;

  /// No description provided for @homeGoalRemaining.
  ///
  /// In pt_BR, this message translates to:
  /// **'faltam {value}'**
  String homeGoalRemaining(String value);

  /// No description provided for @homeGoalPercent.
  ///
  /// In pt_BR, this message translates to:
  /// **'{percent}% da meta'**
  String homeGoalPercent(int percent);

  /// No description provided for @homeDiaryQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que já aconteceu hoje?'**
  String get homeDiaryQuestion;

  /// No description provided for @homeDiaryProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'{done} de {total}'**
  String homeDiaryProgress(int done, int total);

  /// No description provided for @homeDiaryAlcohol.
  ///
  /// In pt_BR, this message translates to:
  /// **'Álcool'**
  String get homeDiaryAlcohol;

  /// No description provided for @homeDiaryAlcoholQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebeu álcool ontem à noite?'**
  String get homeDiaryAlcoholQuestion;

  /// No description provided for @homeBeyond.
  ///
  /// In pt_BR, this message translates to:
  /// **'Além dos dados'**
  String get homeBeyond;

  /// No description provided for @homePremiumKicker.
  ///
  /// In pt_BR, this message translates to:
  /// **'BYND Premium · Body Mind'**
  String get homePremiumKicker;

  /// No description provided for @homePremiumTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corpo e mente lidos juntos'**
  String get homePremiumTitle;

  /// No description provided for @homePremiumBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'O Atlas cruza o seu humor e o estresse com o que a pulseira mede, e mostra o que muda um no outro.'**
  String get homePremiumBody;

  /// No description provided for @homePremiumAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conhecer'**
  String get homePremiumAction;

  /// No description provided for @homeReadingKicker.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leituras · {count} textos'**
  String homeReadingKicker(int count);

  /// No description provided for @homeReadingTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que está por trás dos seus números'**
  String get homeReadingTitle;

  /// No description provided for @homeReadingBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Textos curtos sobre sono, recuperação, treino e força, escritos a partir do que a pulseira mede.'**
  String get homeReadingBody;

  /// No description provided for @homeReadingTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'2 min cada'**
  String get homeReadingTime;

  /// No description provided for @homeReadingAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver leituras'**
  String get homeReadingAction;

  /// No description provided for @homeSiteKicker.
  ///
  /// In pt_BR, this message translates to:
  /// **'BYND · Site oficial'**
  String get homeSiteKicker;

  /// No description provided for @homeSiteTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conheça o site da BYND'**
  String get homeSiteTitle;

  /// No description provided for @homeSiteBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Novidades, como a pulseira mede e as respostas para as dúvidas.'**
  String get homeSiteBody;

  /// No description provided for @homeSiteAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrir site'**
  String get homeSiteAction;

  /// No description provided for @homeBodyAlert.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alerta do corpo'**
  String get homeBodyAlert;

  /// No description provided for @homeRestingHeartRateUsualRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua faixa usual'**
  String get homeRestingHeartRateUsualRange;

  /// No description provided for @homeRestingHeartRateAbove.
  ///
  /// In pt_BR, this message translates to:
  /// **'+{bpm} bpm acima'**
  String homeRestingHeartRateAbove(int bpm);

  /// No description provided for @homeRestingHeartRateBelow.
  ///
  /// In pt_BR, this message translates to:
  /// **'−{bpm} bpm abaixo'**
  String homeRestingHeartRateBelow(int bpm);

  /// No description provided for @homeRestingHeartRateNights.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, =1{1 noite} other{{count} noites seguidas}}'**
  String homeRestingHeartRateNights(int count);

  /// No description provided for @homeRestingHeartRateAlertExplanation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua faixa usa as medições de repouso das últimas 28 noites, com pelo menos 7 noites medidas antes de hoje.'**
  String get homeRestingHeartRateAlertExplanation;

  /// No description provided for @homeDetectedActivity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atividade detectada'**
  String get homeDetectedActivity;

  /// No description provided for @homeDetectedReview.
  ///
  /// In pt_BR, this message translates to:
  /// **'toque para confirmar'**
  String get homeDetectedReview;

  /// No description provided for @homeDetectedRun.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corrida'**
  String get homeDetectedRun;

  /// No description provided for @homeStatusGood.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bom'**
  String get homeStatusGood;

  /// No description provided for @homeStatusAttention.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atenção'**
  String get homeStatusAttention;

  /// No description provided for @homeClose.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar'**
  String get homeClose;

  /// No description provided for @homeSyncGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sincronize a pulseira para acompanhar esta meta.'**
  String get homeSyncGoal;

  /// No description provided for @homeSupportGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de passos'**
  String get homeSupportGoal;

  /// No description provided for @homeMoveGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de tempo ativo'**
  String get homeMoveGoal;

  /// No description provided for @homeGoalConfigure.
  ///
  /// In pt_BR, this message translates to:
  /// **'Configurar plano de sono'**
  String get homeGoalConfigure;

  /// No description provided for @homePremiumDemoPrice.
  ///
  /// In pt_BR, this message translates to:
  /// **'29,90 por mês'**
  String get homePremiumDemoPrice;

  /// No description provided for @homeCycleDayCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia {day} de {total}'**
  String homeCycleDayCount(int day, int total);

  /// No description provided for @homeCycleUntil.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menstruação em {days} dias.'**
  String homeCycleUntil(int days);

  /// No description provided for @homeCyclePeriodPhase.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menstruação'**
  String get homeCyclePeriodPhase;

  /// No description provided for @homeCycleFollicular.
  ///
  /// In pt_BR, this message translates to:
  /// **'Folicular'**
  String get homeCycleFollicular;

  /// No description provided for @homeCycleOvulation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovulação'**
  String get homeCycleOvulation;

  /// No description provided for @homeCycleLuteal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lútea'**
  String get homeCycleLuteal;

  /// No description provided for @homeCycleEstimate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Uma estimativa a partir dos seus registros.'**
  String get homeCycleEstimate;

  /// No description provided for @homeCycleSaveError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar o registro. Tente novamente.'**
  String get homeCycleSaveError;

  /// No description provided for @homeTipDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu dia'**
  String get homeTipDay;

  /// No description provided for @homeTipDayBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todo dia o Atlas escreve aqui como está o seu corpo e o que fazer hoje. Toque em Mostrar mais para ler tudo.'**
  String get homeTipDayBody;

  /// No description provided for @homeTipNotices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alertas e registros'**
  String get homeTipNotices;

  /// No description provided for @homeTipNoticesBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Toque em um alerta para ver o contexto ou revise uma atividade que a pulseira detectou.'**
  String get homeTipNoticesBody;

  /// No description provided for @homeTipSignalsBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os seus números do dia. Deslize para o lado para ver todos e toque em um para abrir a página dele.'**
  String get homeTipSignalsBody;

  /// No description provided for @homeTipNumber.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dica {step} de {total}'**
  String homeTipNumber(int step, int total);

  /// No description provided for @homeTipSkip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pular dicas'**
  String get homeTipSkip;

  /// No description provided for @homeTipNext.
  ///
  /// In pt_BR, this message translates to:
  /// **'Próxima'**
  String get homeTipNext;

  /// No description provided for @homeTipDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entendi'**
  String get homeTipDone;

  /// No description provided for @homeAllSignals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver todos ›'**
  String get homeAllSignals;

  /// No description provided for @homeCustomize.
  ///
  /// In pt_BR, this message translates to:
  /// **'Personalizar a Home'**
  String get homeCustomize;

  /// No description provided for @homeCustomizeHelp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha os 6 sinais que ficam na sua Home e arraste pela alça ≡ para mudar a ordem.'**
  String get homeCustomizeHelp;

  /// No description provided for @homeOnHome.
  ///
  /// In pt_BR, this message translates to:
  /// **'NA HOME'**
  String get homeOnHome;

  /// No description provided for @homeOtherSignals.
  ///
  /// In pt_BR, this message translates to:
  /// **'OUTROS SINAIS'**
  String get homeOtherSignals;

  /// No description provided for @homeSixSlots.
  ///
  /// In pt_BR, this message translates to:
  /// **'A Home tem 6 lugares. Desmarque um antes de escolher outro.'**
  String get homeSixSlots;

  /// No description provided for @homeSave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar'**
  String get homeSave;

  /// No description provided for @homePreferenceFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar sua preferência. Tente novamente.'**
  String get homePreferenceFailed;

  /// No description provided for @homePhoto.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trocar a foto do topo'**
  String get homePhoto;

  /// No description provided for @homeShowMore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar mais'**
  String get homeShowMore;

  /// No description provided for @homeShowLess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar menos'**
  String get homeShowLess;

  /// No description provided for @homeRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get homeRetry;

  /// No description provided for @homeUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar a Home.'**
  String get homeUnavailable;

  /// No description provided for @homeSignIn.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entre na sua conta para ver seus dados.'**
  String get homeSignIn;

  /// No description provided for @homeSignInAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar na conta'**
  String get homeSignInAction;

  /// No description provided for @homeNoMeasurement.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem dados neste dia'**
  String get homeNoMeasurement;

  /// No description provided for @homeSync.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conecte e sincronize sua pulseira para ver seus sinais.'**
  String get homeSync;

  /// No description provided for @homePartial.
  ///
  /// In pt_BR, this message translates to:
  /// **'Algumas informações não foram atualizadas.'**
  String get homePartial;

  /// No description provided for @homeMapaTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que o seu corpo está revelando?'**
  String get homeMapaTitle;

  /// No description provided for @homeMapaBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Uma relação entre seus hábitos, sono, atividade e recuperação começou a aparecer.'**
  String get homeMapaBody;

  /// No description provided for @homeMapaWaiting.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu Mapa está se formando. Continue usando a pulseira para descobrir relações entre seus hábitos e seus sinais.'**
  String get homeMapaWaiting;

  /// No description provided for @homeExploreMapa.
  ///
  /// In pt_BR, this message translates to:
  /// **'Explorar meu Mapa →'**
  String get homeExploreMapa;

  /// No description provided for @homeDiaryKicker.
  ///
  /// In pt_BR, this message translates to:
  /// **'SEU DIÁRIO'**
  String get homeDiaryKicker;

  /// No description provided for @homeDiaryTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como foi o seu dia?'**
  String get homeDiaryTitle;

  /// No description provided for @homeDiaryBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registre alimentação, treino, humor, café e o que mais aconteceu.'**
  String get homeDiaryBody;

  /// No description provided for @homeAddEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar registro +'**
  String get homeAddEntry;

  /// No description provided for @homePatterns.
  ///
  /// In pt_BR, this message translates to:
  /// **'padrões'**
  String get homePatterns;

  /// No description provided for @homeWaitingPatterns.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em formação'**
  String get homeWaitingPatterns;

  /// No description provided for @homeNumbers.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus números'**
  String get homeNumbers;

  /// No description provided for @homeWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'SEMANA · UM PONTO POR DIA'**
  String get homeWeek;

  /// No description provided for @homeMinimum.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mínima'**
  String get homeMinimum;

  /// No description provided for @homeAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Média'**
  String get homeAverage;

  /// No description provided for @homeMaximum.
  ///
  /// In pt_BR, this message translates to:
  /// **'Máxima'**
  String get homeMaximum;

  /// No description provided for @homeHistoryError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar o histórico.'**
  String get homeHistoryError;

  /// No description provided for @homeHistoryEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há medições nesta semana.'**
  String get homeHistoryEmpty;

  /// No description provided for @homeRecommendation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para hoje'**
  String get homeRecommendation;

  /// No description provided for @homeDiary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Diário'**
  String get homeDiary;

  /// No description provided for @homeDiaryEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu dia, do seu jeito. Adicione o primeiro registro.'**
  String get homeDiaryEmpty;

  /// No description provided for @homeNewEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Novo registro'**
  String get homeNewEntry;

  /// No description provided for @homeEntryLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que aconteceu?'**
  String get homeEntryLabel;

  /// No description provided for @homeEntryNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mais detalhes (opcional)'**
  String get homeEntryNote;

  /// No description provided for @homeEntryRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descreva o registro antes de salvar.'**
  String get homeEntryRequired;

  /// No description provided for @homeEntrySaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro salvo.'**
  String get homeEntrySaved;

  /// No description provided for @homeEntryFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Tente novamente.'**
  String get homeEntryFailed;

  /// No description provided for @homeMeal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alimentação'**
  String get homeMeal;

  /// No description provided for @homeTraining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino'**
  String get homeTraining;

  /// No description provided for @homeMood.
  ///
  /// In pt_BR, this message translates to:
  /// **'Humor'**
  String get homeMood;

  /// No description provided for @homeCaffeine.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café'**
  String get homeCaffeine;

  /// No description provided for @homeOther.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outro'**
  String get homeOther;

  /// No description provided for @homeUnknownDirection.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aguardando seus sinais.'**
  String get homeUnknownDirection;

  /// No description provided for @homeDataOnly.
  ///
  /// In pt_BR, this message translates to:
  /// **'Medições da sua pulseira. Os dados ausentes não são estimados.'**
  String get homeDataOnly;

  /// No description provided for @homeSelectedCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'de 6'**
  String get homeSelectedCount;

  /// No description provided for @homeOpenDevice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conectar pulseira'**
  String get homeOpenDevice;

  /// No description provided for @homeRefresh.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizar'**
  String get homeRefresh;

  /// No description provided for @homeDrag.
  ///
  /// In pt_BR, this message translates to:
  /// **'Arrastar para mudar a ordem'**
  String get homeDrag;

  /// No description provided for @homeNoDirection.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sincronize a pulseira para acompanhar a direção do seu dia.'**
  String get homeNoDirection;

  /// No description provided for @homeAccountChanged.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua conta mudou. Feche esta tela e abra novamente para ver os dados atuais.'**
  String get homeAccountChanged;

  /// No description provided for @authWelcome.
  ///
  /// In pt_BR, this message translates to:
  /// **'BEM-VINDO À BYND'**
  String get authWelcome;

  /// No description provided for @authHeadline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu corpo.\nSua direção.'**
  String get authHeadline;

  /// No description provided for @authSubtitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entenda seus sinais. Viva no seu ritmo.'**
  String get authSubtitle;

  /// No description provided for @authEmailContinue.
  ///
  /// In pt_BR, this message translates to:
  /// **'Continuar com e-mail'**
  String get authEmailContinue;

  /// No description provided for @authGoogleContinue.
  ///
  /// In pt_BR, this message translates to:
  /// **'Continuar com Google'**
  String get authGoogleContinue;

  /// No description provided for @authDeleteAccount.
  ///
  /// In pt_BR, this message translates to:
  /// **'Excluir conta'**
  String get authDeleteAccount;

  /// No description provided for @authDeleteAccountBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Isso exclui permanentemente sua conta BYND e seus dados pessoais. Esta ação não pode ser desfeita. Excluir a conta não cancela sua assinatura na App Store ou Google Play; gerencie-a nos ajustes da loja. Se o acesso da Apple não puder ser removido automaticamente, você receberá instruções para removê-lo nos ajustes da sua Conta Apple.'**
  String get authDeleteAccountBody;

  /// No description provided for @authDeleteCancel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cancelar'**
  String get authDeleteCancel;

  /// No description provided for @authAccountDeleted.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua conta BYND foi excluída.'**
  String get authAccountDeleted;

  /// No description provided for @authDeleteAccountError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível confirmar a exclusão da conta. Tente novamente ou entre em contato com o suporte.'**
  String get authDeleteAccountError;

  /// No description provided for @authAppleManualRevoke.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua conta BYND foi excluída. Para remover o acesso da Apple, abra Ajustes → seu nome → Iniciar sessão com a Apple → BYND e pare de usar o recurso.'**
  String get authAppleManualRevoke;

  /// No description provided for @authAppleAccessHelp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Instruções da Apple'**
  String get authAppleAccessHelp;

  /// No description provided for @authAppleContinue.
  ///
  /// In pt_BR, this message translates to:
  /// **'Continuar com Apple'**
  String get authAppleContinue;

  /// No description provided for @authEmailTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Qual é o seu e-mail?'**
  String get authEmailTitle;

  /// No description provided for @authEmailBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vamos enviar um código para você entrar. Sem senha.'**
  String get authEmailBody;

  /// No description provided for @authAccountHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'No primeiro acesso, você pode criar sua conta por aqui.'**
  String get authAccountHint;

  /// No description provided for @authEmailLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'E-mail'**
  String get authEmailLabel;

  /// No description provided for @authEmailHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'voce@exemplo.com'**
  String get authEmailHint;

  /// No description provided for @authSendCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar código'**
  String get authSendCode;

  /// No description provided for @authCodeTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira seu e-mail'**
  String get authCodeTitle;

  /// No description provided for @authCodeInstruction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviamos um código de 6 dígitos para'**
  String get authCodeInstruction;

  /// No description provided for @authCodeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código de verificação'**
  String get authCodeLabel;

  /// No description provided for @authCodeHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'000000'**
  String get authCodeHint;

  /// No description provided for @authEditEmail.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alterar e-mail'**
  String get authEditEmail;

  /// No description provided for @authSendingCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviando código…'**
  String get authSendingCode;

  /// No description provided for @authCheckingCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Verificando código…'**
  String get authCheckingCode;

  /// No description provided for @authRetrySend.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar enviar novamente'**
  String get authRetrySend;

  /// No description provided for @authRetryVerify.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar verificar novamente'**
  String get authRetryVerify;

  /// No description provided for @authWaitSeconds.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tente novamente em {seconds}s'**
  String authWaitSeconds(int seconds);

  /// No description provided for @authSignIn.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar conta e entrar'**
  String get authCreateAccount;

  /// No description provided for @authResend.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reenviar código'**
  String get authResend;

  /// No description provided for @authResendIn.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reenviar em {seconds}s'**
  String authResendIn(int seconds);

  /// No description provided for @authSpamHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não chegou? Confira a caixa de spam.'**
  String get authSpamHint;

  /// No description provided for @authCodeSent.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código enviado. Confira também a caixa de spam.'**
  String get authCodeSent;

  /// No description provided for @authInvalidEmail.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe um e-mail válido.'**
  String get authInvalidEmail;

  /// No description provided for @authInvalidCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Digite os 6 números do código.'**
  String get authInvalidCode;

  /// No description provided for @authCodeRejected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível validar o código. Confira os números ou peça outro.'**
  String get authCodeRejected;

  /// No description provided for @authCodeExpired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esse código expirou. Peça um novo para continuar.'**
  String get authCodeExpired;

  /// No description provided for @authNetworkError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível conectar. Confira sua conexão e tente novamente.'**
  String get authNetworkError;

  /// No description provided for @authServerError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível entrar agora. Tente novamente em instantes.'**
  String get authServerError;

  /// No description provided for @authRateLimited.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aguarde um pouco antes de tentar novamente.'**
  String get authRateLimited;

  /// No description provided for @authStorageError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar seu acesso neste dispositivo. Tente novamente.'**
  String get authStorageError;

  /// No description provided for @authGoogleError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível entrar com Google. Tente novamente ou use seu e-mail.'**
  String get authGoogleError;

  /// No description provided for @authGoogleConfigurationError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta versão precisa de uma atualização na configuração do login com Google. Use seu e-mail para continuar.'**
  String get authGoogleConfigurationError;

  /// No description provided for @authAppleError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível entrar com Apple. Tente novamente ou use seu e-mail.'**
  String get authAppleError;

  /// No description provided for @authSessionExpired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu acesso expirou. Entre novamente para continuar.'**
  String get authSessionExpired;

  /// No description provided for @authConsentTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus dados de saúde, sua escolha'**
  String get authConsentTitle;

  /// No description provided for @authConsentBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'A BYND usa os sinais de saúde coletados pela sua pulseira, como frequência cardíaca, VFC, sono e atividade, para gerar informações pessoais sobre o seu corpo. Para criar sua conta, precisamos do seu consentimento para esse tratamento.'**
  String get authConsentBody;

  /// No description provided for @authConsentLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Concordo com o tratamento dos meus dados de saúde para gerar informações pessoais, conforme descrito na Política de Proteção de Dados.'**
  String get authConsentLabel;

  /// No description provided for @authConsentRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para criar sua conta, confirme sua escolha sobre os dados de saúde.'**
  String get authConsentRequired;

  /// No description provided for @authConsentAccept.
  ///
  /// In pt_BR, this message translates to:
  /// **'Concordar e continuar'**
  String get authConsentAccept;

  /// No description provided for @authConsentDecline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Agora não'**
  String get authConsentDecline;

  /// No description provided for @authTerms.
  ///
  /// In pt_BR, this message translates to:
  /// **'Termos de Uso'**
  String get authTerms;

  /// No description provided for @authDataProtection.
  ///
  /// In pt_BR, this message translates to:
  /// **'Política de Proteção de Dados'**
  String get authDataProtection;

  /// No description provided for @authTermsAcceptLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Li e concordo com os Termos de Uso'**
  String get authTermsAcceptLabel;

  /// No description provided for @authTermsRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leia e aceite os Termos de Uso para criar sua conta.'**
  String get authTermsRequired;

  /// No description provided for @authLegalTranslationNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tradução em inglês para consulta. O documento original em português está disponível abaixo.'**
  String get authLegalTranslationNote;

  /// No description provided for @authShareOriginalPdf.
  ///
  /// In pt_BR, this message translates to:
  /// **'Compartilhar PDF original'**
  String get authShareOriginalPdf;

  /// No description provided for @authLegalFileError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível abrir este documento. Tente novamente.'**
  String get authLegalFileError;

  /// No description provided for @authPrivacy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Privacidade'**
  String get authPrivacy;

  /// No description provided for @authPrivacyLink.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como usamos seus dados'**
  String get authPrivacyLink;

  /// No description provided for @authPrivacyTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus dados na BYND'**
  String get authPrivacyTitle;

  /// No description provided for @authPrivacyPurposeTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para entender seus sinais'**
  String get authPrivacyPurposeTitle;

  /// No description provided for @authPrivacyPurpose.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os dados de saúde da pulseira e os registros que você adiciona permitem apresentar informações sobre sono, atividade e outros sinais do seu corpo.'**
  String get authPrivacyPurpose;

  /// No description provided for @authPrivacyChoiceTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Uma escolha explícita'**
  String get authPrivacyChoiceTitle;

  /// No description provided for @authPrivacyChoice.
  ///
  /// In pt_BR, this message translates to:
  /// **'A criação da conta exige seu consentimento para o tratamento dos dados de saúde. Você pode ler estas informações e voltar sem concordar; nesse caso, nenhuma conta será criada por esta etapa.'**
  String get authPrivacyChoice;

  /// No description provided for @authPrivacyAccessTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu acesso'**
  String get authPrivacyAccessTitle;

  /// No description provided for @authPrivacyAccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'O acesso por e-mail usa um código temporário. Guarde esse código só para você. A sessão permanece no dispositivo até você sair ou o acesso expirar.'**
  String get authPrivacyAccess;

  /// No description provided for @authLegalFootnote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leia os Termos de Uso e a Política de Proteção de Dados antes de continuar.'**
  String get authLegalFootnote;

  /// No description provided for @authLegalAgreementLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Li e concordo com os {terms} e a {policy}.'**
  String authLegalAgreementLabel(String terms, String policy);

  /// No description provided for @authRestore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Preparando seu acesso…'**
  String get authRestore;

  /// No description provided for @authSignOutTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sair da sua conta?'**
  String get authSignOutTitle;

  /// No description provided for @authSignOutBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você poderá entrar novamente com seu e-mail ou com Google.'**
  String get authSignOutBody;

  /// No description provided for @authSignOutConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sair'**
  String get authSignOutConfirm;

  /// No description provided for @authCancel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cancelar'**
  String get authCancel;

  /// No description provided for @authSignOutFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você saiu, mas não foi possível limpar todos os dados locais. Tente reiniciar o app.'**
  String get authSignOutFailed;

  /// No description provided for @authBackground.
  ///
  /// In pt_BR, this message translates to:
  /// **'Paisagem {index} de {total}'**
  String authBackground(int index, int total);

  /// No description provided for @authChangeLanguage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alterar idioma'**
  String get authChangeLanguage;

  /// No description provided for @communityMyGroups.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meus grupos'**
  String get communityMyGroups;

  /// No description provided for @communityEmptyGroups.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum grupo ainda. Crie um ou entre com um convite.'**
  String get communityEmptyGroups;

  /// No description provided for @communityToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para hoje'**
  String get communityToday;

  /// No description provided for @communityMarkDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcar como feito'**
  String get communityMarkDone;

  /// No description provided for @communityMarkedDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia marcado como feito.'**
  String get communityMarkedDone;

  /// No description provided for @communityDoneToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feito hoje'**
  String get communityDoneToday;

  /// No description provided for @communityRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get communityRetry;

  /// No description provided for @communityAccept.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aceitar'**
  String get communityAccept;

  /// No description provided for @communityDecline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recusar'**
  String get communityDecline;

  /// No description provided for @communityMemberCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count} pessoas'**
  String communityMemberCount(Object count);

  /// No description provided for @communityCheckinLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'check-in'**
  String get communityCheckinLabel;

  /// No description provided for @communityRankOf.
  ///
  /// In pt_BR, this message translates to:
  /// **'de {total}'**
  String communityRankOf(Object total);

  /// No description provided for @communityDaysTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'desafio de {days} dias'**
  String communityDaysTotal(Object days);

  /// No description provided for @communityEmptyChat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma mensagem ainda. Diga oi!'**
  String get communityEmptyChat;

  /// No description provided for @communityDayToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hoje'**
  String get communityDayToday;

  /// No description provided for @communityDayYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ontem'**
  String get communityDayYesterday;

  /// No description provided for @communityMessageRecalled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mensagem removida'**
  String get communityMessageRecalled;

  /// No description provided for @communitySendHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mensagem para o grupo'**
  String get communitySendHint;

  /// No description provided for @communityInvitationFrom.
  ///
  /// In pt_BR, this message translates to:
  /// **'{inviter} convidou você para \"{group}\"'**
  String communityInvitationFrom(Object group, Object inviter);

  /// No description provided for @communityNewCover.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar grupo\nou entrar com código'**
  String get communityNewCover;

  /// No description provided for @communityInviteFromShort.
  ///
  /// In pt_BR, this message translates to:
  /// **'convite de {name}'**
  String communityInviteFromShort(Object name);

  /// No description provided for @communityRankBadge.
  ///
  /// In pt_BR, this message translates to:
  /// **'{rank}º no desafio de {total}'**
  String communityRankBadge(Object rank, Object total);

  /// No description provided for @communityParaHoje.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para hoje'**
  String get communityParaHoje;

  /// No description provided for @communityPickChallenge.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolher um desafio'**
  String get communityPickChallenge;

  /// No description provided for @communityPickChallengeSub.
  ///
  /// In pt_BR, this message translates to:
  /// **'sozinho ou com o seu grupo'**
  String get communityPickChallengeSub;

  /// No description provided for @communityDayOfTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'dia {day} de {total}'**
  String communityDayOfTotal(Object day, Object total);

  /// No description provided for @communityMuralToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'No grupo hoje'**
  String get communityMuralToday;

  /// No description provided for @communityMuralYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'No grupo ontem'**
  String get communityMuralYesterday;

  /// No description provided for @communityMuralIntro.
  ///
  /// In pt_BR, this message translates to:
  /// **'Do mais novo para o mais antigo. Toque em \"Dar força\" para apoiar.'**
  String get communityMuralIntro;

  /// No description provided for @communityNoCheckinsToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum check-in hoje ainda. Quem fizer aparece aqui.'**
  String get communityNoCheckinsToday;

  /// No description provided for @communityNoCheckinsYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum check-in ontem.'**
  String get communityNoCheckinsYesterday;

  /// No description provided for @communityAtlasKicker.
  ///
  /// In pt_BR, this message translates to:
  /// **'ATLAS · RESUMO DO GRUPO'**
  String get communityAtlasKicker;

  /// No description provided for @communityCheer.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dar força'**
  String get communityCheer;

  /// No description provided for @communityCheerSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dar força chega em breve.'**
  String get communityCheerSoon;

  /// No description provided for @communityRespond.
  ///
  /// In pt_BR, this message translates to:
  /// **'Responder'**
  String get communityRespond;

  /// No description provided for @communityOpenGroupChat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrir a conversa do grupo'**
  String get communityOpenGroupChat;

  /// No description provided for @communityCheckinText.
  ///
  /// In pt_BR, this message translates to:
  /// **'✓ Check-in de hoje'**
  String get communityCheckinText;

  /// No description provided for @communityNewTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Novo'**
  String get communityNewTitle;

  /// No description provided for @communityTabChallenges.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desafios'**
  String get communityTabChallenges;

  /// No description provided for @communityTabCreateGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar grupo'**
  String get communityTabCreateGroup;

  /// No description provided for @communityTabCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código'**
  String get communityTabCode;

  /// No description provided for @communityChallengesIntro.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desafios criados pela BYND com especialistas. Faça sozinho ou leve para o seu grupo.'**
  String get communityChallengesIntro;

  /// No description provided for @communityDetailsOpen.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver detalhes'**
  String get communityDetailsOpen;

  /// No description provided for @communityDetailsClose.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fechar'**
  String get communityDetailsClose;

  /// No description provided for @communityChallengeWhy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Por que funciona'**
  String get communityChallengeWhy;

  /// No description provided for @communityChallengeDaily.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todo dia'**
  String get communityChallengeDaily;

  /// No description provided for @communityEnrolledBadge.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você está neste desafio'**
  String get communityEnrolledBadge;

  /// No description provided for @communityStartToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começar hoje'**
  String get communityStartToday;

  /// No description provided for @communityChallengeLeave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sair do desafio'**
  String get communityChallengeLeave;

  /// No description provided for @communityStepName.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 · Nome do grupo'**
  String get communityStepName;

  /// No description provided for @communityStepInvite.
  ///
  /// In pt_BR, this message translates to:
  /// **'2 · Quem você quer chamar (e-mail)'**
  String get communityStepInvite;

  /// No description provided for @communityCodeIntro.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recebeu um convite? Digite o código do grupo (ele vem no link ou na mensagem de quem te chamou).'**
  String get communityCodeIntro;

  /// No description provided for @communityCodeHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'ABCD-EFGH-JKLM'**
  String get communityCodeHint;

  /// No description provided for @communityInviteShowCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar código do convite'**
  String get communityInviteShowCode;

  /// No description provided for @communityInviteLinkByEmail.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrir e-mail com o link do convite'**
  String get communityInviteLinkByEmail;

  /// No description provided for @communityInviteCopyCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Copiar código'**
  String get communityInviteCopyCode;

  /// No description provided for @communityInviteShareCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Compartilhar convite'**
  String get communityInviteShareCode;

  /// No description provided for @communityInviteRotateCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Substituir código'**
  String get communityInviteRotateCode;

  /// No description provided for @communityInviteRevokeCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revogar código'**
  String get communityInviteRevokeCode;

  /// No description provided for @communityInviteCodeCopied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código copiado.'**
  String get communityInviteCodeCopied;

  /// No description provided for @communityInviteCodeRevoked.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código do convite revogado.'**
  String get communityInviteCodeRevoked;

  /// No description provided for @communityInvitePickContact.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolher um e-mail dos contatos'**
  String get communityInvitePickContact;

  /// No description provided for @communityInviteInvalidEmail.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe um endereço de e-mail válido.'**
  String get communityInviteInvalidEmail;

  /// No description provided for @communityInviteCodeInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe o código de convite de 12 caracteres.'**
  String get communityInviteCodeInvalid;

  /// No description provided for @communityInviteJoinConsent.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entre no grupo para ver os membros e participar da conversa.'**
  String get communityInviteJoinConsent;

  /// No description provided for @communityInviteExpires.
  ///
  /// In pt_BR, this message translates to:
  /// **'Válido até {date}. Quem tiver o código pode entrar antes dessa data.'**
  String communityInviteExpires(String date);

  /// No description provided for @communityInviteShareText.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entre no meu grupo {group} na BYND. Abra Comunidade → Entrar com código e digite {code}.'**
  String communityInviteShareText(String group, String code);

  /// No description provided for @communityInviteBatchResult.
  ///
  /// In pt_BR, this message translates to:
  /// **'Convites enviados: {sent}. Falharam: {failed}.'**
  String communityInviteBatchResult(int sent, int failed);

  /// No description provided for @communityCodeGo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar no grupo'**
  String get communityCodeGo;

  /// No description provided for @communityCodeSoon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar por código chega em breve.'**
  String get communityCodeSoon;

  /// No description provided for @communityAjustesTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Grupo'**
  String get communityAjustesTitle;

  /// No description provided for @communityAjustesInvite.
  ///
  /// In pt_BR, this message translates to:
  /// **'+ Convidar'**
  String get communityAjustesInvite;

  /// No description provided for @communityPlacarTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Placar'**
  String get communityPlacarTitle;

  /// No description provided for @communityRoleAdmin.
  ///
  /// In pt_BR, this message translates to:
  /// **'admin'**
  String get communityRoleAdmin;

  /// No description provided for @communityNotifTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos'**
  String get communityNotifTitle;

  /// No description provided for @communityNotifMessages.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mensagens'**
  String get communityNotifMessages;

  /// No description provided for @communityChatMute.
  ///
  /// In pt_BR, this message translates to:
  /// **'Silenciar mensagens'**
  String get communityChatMute;

  /// No description provided for @communityChatUnmute.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ativar mensagens'**
  String get communityChatUnmute;

  /// No description provided for @communityChatMutedHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Só menções @ vão te notificar'**
  String get communityChatMutedHint;

  /// No description provided for @communityLeaveDoubleTap.
  ///
  /// In pt_BR, this message translates to:
  /// **'Toque de novo para sair'**
  String get communityLeaveDoubleTap;

  /// No description provided for @communityInviteTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Convidar para o grupo'**
  String get communityInviteTitle;

  /// No description provided for @communityInviteEmailHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'nome@exemplo.com'**
  String get communityInviteEmailHint;

  /// No description provided for @communityInviteSend.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar'**
  String get communityInviteSend;

  /// No description provided for @communityInviteSuccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Convite enviado.'**
  String get communityInviteSuccess;

  /// No description provided for @communityMembersTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pessoas · {count}'**
  String communityMembersTitle(Object count);

  /// No description provided for @communityLeaveGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sair do grupo'**
  String get communityLeaveGroup;

  /// No description provided for @communityGoalsTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Objetivos'**
  String get communityGoalsTitle;

  /// No description provided for @communityNoGoals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum objetivo neste grupo ainda.'**
  String get communityNoGoals;

  /// No description provided for @communityCreateIntro.
  ///
  /// In pt_BR, this message translates to:
  /// **'Um grupo é para fazer desafios juntos, comparar os números do objetivo e conversar.'**
  String get communityCreateIntro;

  /// No description provided for @communityGroupName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nome do grupo'**
  String get communityGroupName;

  /// No description provided for @communityGroupNameHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ex.: Corrida das 6h, Família, Trabalho'**
  String get communityGroupNameHint;

  /// No description provided for @communityGroupDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descrição'**
  String get communityGroupDescription;

  /// No description provided for @communityGroupDescriptionHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sobre o que é o grupo?'**
  String get communityGroupDescriptionHint;

  /// No description provided for @communityInviteEmails.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quem você quer chamar'**
  String get communityInviteEmails;

  /// No description provided for @communityInviteEmailsHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'e-mails separados por vírgula'**
  String get communityInviteEmailsHint;

  /// No description provided for @communityGroupCreate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar grupo'**
  String get communityGroupCreate;

  /// No description provided for @communityCreating.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criando...'**
  String get communityCreating;

  /// No description provided for @communityGroupCreated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Grupo criado · {count} convite(s) enviado(s).'**
  String communityGroupCreated(Object count);

  /// No description provided for @communityCreateNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pode criar sem ninguém: depois de criar, você chama mais gente nos ajustes do grupo.'**
  String get communityCreateNote;

  /// No description provided for @communityPublicGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'Grupo público'**
  String get communityPublicGroup;

  /// No description provided for @communityJoin.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar'**
  String get communityJoin;

  /// No description provided for @communityJoinedGroup.
  ///
  /// In pt_BR, this message translates to:
  /// **'Boas-vindas ao grupo!'**
  String get communityJoinedGroup;

  /// No description provided for @atlasInsights.
  ///
  /// In pt_BR, this message translates to:
  /// **'Insights'**
  String get atlasInsights;

  /// No description provided for @atlasChat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conversar com o ATLAS'**
  String get atlasChat;

  /// No description provided for @insightsTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// No description provided for @insightsRefresh.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizar'**
  String get insightsRefresh;

  /// No description provided for @insightsError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar os insights. Puxe para baixo e tente novamente.'**
  String get insightsError;

  /// No description provided for @insightsEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum insight ainda. Continue sincronizando a pulseira — o ATLAS fala quando seus dados contam algo que vale a pena saber.'**
  String get insightsEmpty;

  /// No description provided for @insightsFactors.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que pode estar envolvido'**
  String get insightsFactors;

  /// No description provided for @insightsActions.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você pode experimentar'**
  String get insightsActions;

  /// No description provided for @chatTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atlas'**
  String get chatTitle;

  /// No description provided for @chatAttachments.
  ///
  /// In pt_BR, this message translates to:
  /// **'Anexos e conversas'**
  String get chatAttachments;

  /// No description provided for @chatPreviousConversations.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conversas anteriores'**
  String get chatPreviousConversations;

  /// No description provided for @chatChooseImage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar imagem'**
  String get chatChooseImage;

  /// No description provided for @chatTakePhoto.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tirar foto'**
  String get chatTakePhoto;

  /// No description provided for @chatChoosePdf.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar exame (PDF)'**
  String get chatChoosePdf;

  /// No description provided for @chatRemoveAttachment.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remover anexo'**
  String get chatRemoveAttachment;

  /// No description provided for @chatSend.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviar mensagem'**
  String get chatSend;

  /// No description provided for @chatStopGeneration.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parar resposta'**
  String get chatStopGeneration;

  /// No description provided for @chatStopVoice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parar ditado'**
  String get chatStopVoice;

  /// No description provided for @chatVoiceInput.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ditar pergunta'**
  String get chatVoiceInput;

  /// No description provided for @chatListening.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ouvindo…'**
  String get chatListening;

  /// No description provided for @chatOpeningAttachment.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrindo arquivo…'**
  String get chatOpeningAttachment;

  /// No description provided for @chatReadingAttachment.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lendo anexo…'**
  String get chatReadingAttachment;

  /// No description provided for @chatReadAttachment.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você consegue ler neste anexo?'**
  String get chatReadAttachment;

  /// No description provided for @chatAttachmentUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'O Atlas não consegue receber anexos no momento.'**
  String get chatAttachmentUnavailable;

  /// No description provided for @chatAttachmentTooLarge.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha um arquivo de até 6 MB.'**
  String get chatAttachmentTooLarge;

  /// No description provided for @chatAttachmentType.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha uma imagem JPEG, PNG ou WebP, ou um arquivo PDF.'**
  String get chatAttachmentType;

  /// No description provided for @chatAttachmentFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível abrir o arquivo. Tente novamente.'**
  String get chatAttachmentFailed;

  /// No description provided for @chatCameraUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'A câmera não está disponível. Verifique a permissão ou escolha uma imagem.'**
  String get chatCameraUnavailable;

  /// No description provided for @chatVoiceUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'O ditado está indisponível. Verifique a permissão do microfone ou digite sua pergunta.'**
  String get chatVoiceUnavailable;

  /// No description provided for @chatVoiceUnrecognized.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não consegui entender o áudio. Tente falar de novo.'**
  String get chatVoiceUnrecognized;

  /// No description provided for @chatMessageTooLong.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encurte a mensagem para até 4.000 caracteres.'**
  String get chatMessageTooLong;

  /// No description provided for @chatNew.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nova conversa'**
  String get chatNew;

  /// No description provided for @chatEmptyHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pergunte sobre sono, recuperação, estresse ou prontidão para treinar. O ATLAS responde com os seus dados e explica o que significam.'**
  String get chatEmptyHint;

  /// No description provided for @chatInputHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pergunte ao Atlas'**
  String get chatInputHint;

  /// No description provided for @menuMapa.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mapa'**
  String get menuMapa;

  /// No description provided for @chatSug1.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como estou?'**
  String get chatSug1;

  /// No description provided for @chatSug2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Me dá um resumo do meu dia'**
  String get chatSug2;

  /// No description provided for @chatSug3.
  ///
  /// In pt_BR, this message translates to:
  /// **'Por que a VFC não volta?'**
  String get chatSug3;

  /// No description provided for @chatHistoryTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conversas'**
  String get chatHistoryTitle;

  /// No description provided for @chatHistoryEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma conversa ainda.'**
  String get chatHistoryEmpty;

  /// No description provided for @chatHistoryUntitled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conversa sem título'**
  String get chatHistoryUntitled;

  /// No description provided for @chatContinueLast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Continuar última conversa'**
  String get chatContinueLast;

  /// No description provided for @healthGroupSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sono'**
  String get healthGroupSleep;

  /// No description provided for @healthGroupEnergy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Energia'**
  String get healthGroupEnergy;

  /// No description provided for @healthGroupMetabolism.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metabolismo'**
  String get healthGroupMetabolism;

  /// No description provided for @healthGroupHeartBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Coração e corpo'**
  String get healthGroupHeartBody;

  /// No description provided for @healthGroupBreathOxygen.
  ///
  /// In pt_BR, this message translates to:
  /// **'Respiração e oxigênio'**
  String get healthGroupBreathOxygen;

  /// No description provided for @healthGroupLongevity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Longevidade'**
  String get healthGroupLongevity;

  /// No description provided for @healthPanelTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Painel de saúde'**
  String get healthPanelTitle;

  /// No description provided for @healthPanelRecoveryScore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nota de recuperação'**
  String get healthPanelRecoveryScore;

  /// No description provided for @healthPanelSleepScore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nota do sono'**
  String get healthPanelSleepScore;

  /// No description provided for @healthPanelFairSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Regular'**
  String get healthPanelFairSleep;

  /// No description provided for @healthPanelRhythmLate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atrasado'**
  String get healthPanelRhythmLate;

  /// No description provided for @healthPanelRhythmEarly.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adiantado'**
  String get healthPanelRhythmEarly;

  /// No description provided for @healthPanelRhythmAligned.
  ///
  /// In pt_BR, this message translates to:
  /// **'No horário'**
  String get healthPanelRhythmAligned;

  /// No description provided for @healthPanelRhythmBaseline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem referência habitual'**
  String get healthPanelRhythmBaseline;

  /// No description provided for @healthPanelMind.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mente'**
  String get healthPanelMind;

  /// No description provided for @healthPanelRecordedStress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estresse registrado'**
  String get healthPanelRecordedStress;

  /// No description provided for @healthPanelRestingHeartRate.
  ///
  /// In pt_BR, this message translates to:
  /// **'FC em repouso'**
  String get healthPanelRestingHeartRate;

  /// No description provided for @healthPanelDeficit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Déficit'**
  String get healthPanelDeficit;

  /// No description provided for @healthPanelSurplus.
  ///
  /// In pt_BR, this message translates to:
  /// **'Superávit'**
  String get healthPanelSurplus;

  /// No description provided for @healthPanelMap.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mapa'**
  String get healthPanelMap;

  /// No description provided for @healthPanelPatterns.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que se repete'**
  String get healthPanelPatterns;

  /// No description provided for @healthPanelPatternUnit.
  ///
  /// In pt_BR, this message translates to:
  /// **'padrões'**
  String get healthPanelPatternUnit;

  /// No description provided for @healthPanelCycleDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia do ciclo'**
  String get healthPanelCycleDay;

  /// No description provided for @healthPanelCycleTotal.
  ///
  /// In pt_BR, this message translates to:
  /// **'de {length}'**
  String healthPanelCycleTotal(int length);

  /// No description provided for @healthPanelLabs.
  ///
  /// In pt_BR, this message translates to:
  /// **'BYND Labs'**
  String get healthPanelLabs;

  /// No description provided for @healthPanelExams.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exames'**
  String get healthPanelExams;

  /// No description provided for @healthPanelBiologicalAge.
  ///
  /// In pt_BR, this message translates to:
  /// **'Idade biológica'**
  String get healthPanelBiologicalAge;

  /// No description provided for @healthPanelUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Indisponível no app'**
  String get healthPanelUnavailable;

  /// No description provided for @healthPanelLoading.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregando…'**
  String get healthPanelLoading;

  /// No description provided for @memoriaTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Memória'**
  String get memoriaTitle;

  /// No description provided for @memoriaHeroTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que o Atlas sabe de você'**
  String get memoriaHeroTitle;

  /// No description provided for @memoriaHeroSub.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quanto mais ele sabe, melhores as respostas.'**
  String get memoriaHeroSub;

  /// No description provided for @memoriaKicker.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que ele guardou'**
  String get memoriaKicker;

  /// No description provided for @memoriaScheduled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Agendada'**
  String get memoriaScheduled;

  /// No description provided for @memoriaCurrent.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atual'**
  String get memoriaCurrent;

  /// No description provided for @memoriaPast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou'**
  String get memoriaPast;

  /// No description provided for @memoriaTold.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você contou'**
  String get memoriaTold;

  /// No description provided for @memoriaPerceived.
  ///
  /// In pt_BR, this message translates to:
  /// **'O Atlas percebeu'**
  String get memoriaPerceived;

  /// No description provided for @memoriaSince.
  ///
  /// In pt_BR, this message translates to:
  /// **'desde'**
  String get memoriaSince;

  /// No description provided for @memoriaCategoryRoutine.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rotina'**
  String get memoriaCategoryRoutine;

  /// No description provided for @memoriaCategoryTraining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino'**
  String get memoriaCategoryTraining;

  /// No description provided for @memoriaCategoryGoals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Objetivos'**
  String get memoriaCategoryGoals;

  /// No description provided for @memoriaCategoryHealth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saúde'**
  String get memoriaCategoryHealth;

  /// No description provided for @memoriaCategoryMood.
  ///
  /// In pt_BR, this message translates to:
  /// **'Humor'**
  String get memoriaCategoryMood;

  /// No description provided for @memoriaCategoryPersonal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu jeito'**
  String get memoriaCategoryPersonal;

  /// No description provided for @memoriaCandidate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em teste'**
  String get memoriaCandidate;

  /// No description provided for @memoriaConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirmar'**
  String get memoriaConfirm;

  /// No description provided for @memoriaEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nada guardado aqui.'**
  String get memoriaEmpty;

  /// No description provided for @memoriaLoadError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar suas memórias.'**
  String get memoriaLoadError;

  /// No description provided for @diaryCatalogAguaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Beber água'**
  String get diaryCatalogAguaLabel;

  /// No description provided for @diaryCatalogAguaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebeu água?'**
  String get diaryCatalogAguaPrompt;

  /// No description provided for @diaryCatalogProtLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comer proteína'**
  String get diaryCatalogProtLabel;

  /// No description provided for @diaryCatalogProtPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu proteína nas refeições?'**
  String get diaryCatalogProtPrompt;

  /// No description provided for @diaryCatalogFrutLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fruta e verdura'**
  String get diaryCatalogFrutLabel;

  /// No description provided for @diaryCatalogFrutPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu fruta e verdura?'**
  String get diaryCatalogFrutPrompt;

  /// No description provided for @diaryCatalogJantarLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantar até as 20h'**
  String get diaryCatalogJantarLabel;

  /// No description provided for @diaryCatalogJantarPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantou até as 20h?'**
  String get diaryCatalogJantarPrompt;

  /// No description provided for @diaryCatalogDoceLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Doce'**
  String get diaryCatalogDoceLabel;

  /// No description provided for @diaryCatalogDocePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu doce?'**
  String get diaryCatalogDocePrompt;

  /// No description provided for @diaryCatalogAlcLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Álcool'**
  String get diaryCatalogAlcLabel;

  /// No description provided for @diaryCatalogAlcPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebeu álcool?'**
  String get diaryCatalogAlcPrompt;

  /// No description provided for @diaryCatalogCafe15Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café depois das 15h'**
  String get diaryCatalogCafe15Label;

  /// No description provided for @diaryCatalogCafe15Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café depois das 15h?'**
  String get diaryCatalogCafe15Prompt;

  /// No description provided for @diaryCatalogRefriLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refrigerante'**
  String get diaryCatalogRefriLabel;

  /// No description provided for @diaryCatalogRefriPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou refrigerante?'**
  String get diaryCatalogRefriPrompt;

  /// No description provided for @diaryCatalogCafeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café'**
  String get diaryCatalogCafeLabel;

  /// No description provided for @diaryCatalogCafePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café?'**
  String get diaryCatalogCafePrompt;

  /// No description provided for @diaryCatalogTelaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Celular na cama'**
  String get diaryCatalogTelaLabel;

  /// No description provided for @diaryCatalogTelaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou o celular na cama?'**
  String get diaryCatalogTelaPrompt;

  /// No description provided for @diaryCatalogLuzLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sol pela manhã'**
  String get diaryCatalogLuzLabel;

  /// No description provided for @diaryCatalogLuzPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou sol de manhã?'**
  String get diaryCatalogLuzPrompt;

  /// No description provided for @diaryCatalogLerLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ler antes de dormir'**
  String get diaryCatalogLerLabel;

  /// No description provided for @diaryCatalogLerPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leu antes de dormir?'**
  String get diaryCatalogLerPrompt;

  /// No description provided for @diaryCatalogRespLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Respiração'**
  String get diaryCatalogRespLabel;

  /// No description provided for @diaryCatalogRespPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez a respiração?'**
  String get diaryCatalogRespPrompt;

  /// No description provided for @diaryCatalogMeditLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meditar'**
  String get diaryCatalogMeditLabel;

  /// No description provided for @diaryCatalogMeditPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meditou?'**
  String get diaryCatalogMeditPrompt;

  /// No description provided for @diaryCatalogGratLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escrever 3 gratidões'**
  String get diaryCatalogGratLabel;

  /// No description provided for @diaryCatalogGratPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escreveu as gratidões?'**
  String get diaryCatalogGratPrompt;

  /// No description provided for @diaryCatalogGeloLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Banho gelado'**
  String get diaryCatalogGeloLabel;

  /// No description provided for @diaryCatalogGeloPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou banho gelado?'**
  String get diaryCatalogGeloPrompt;

  /// No description provided for @diaryCatalogAlongLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alongar'**
  String get diaryCatalogAlongLabel;

  /// No description provided for @diaryCatalogAlongPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alongou?'**
  String get diaryCatalogAlongPrompt;

  /// No description provided for @diaryCatalogDorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor muscular'**
  String get diaryCatalogDorLabel;

  /// No description provided for @diaryCatalogDorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor muscular?'**
  String get diaryCatalogDorPrompt;

  /// No description provided for @diaryCatalogRemedioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomar o remédio'**
  String get diaryCatalogRemedioLabel;

  /// No description provided for @diaryCatalogRemedioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou o remédio?'**
  String get diaryCatalogRemedioPrompt;

  /// No description provided for @diaryCatalogGlpLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aplicar o GLP-1'**
  String get diaryCatalogGlpLabel;

  /// No description provided for @diaryCatalogGlpPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aplicou o GLP-1?'**
  String get diaryCatalogGlpPrompt;

  /// No description provided for @diaryCatalogCreatLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Creatina'**
  String get diaryCatalogCreatLabel;

  /// No description provided for @diaryCatalogCreatPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou creatina?'**
  String get diaryCatalogCreatPrompt;

  /// No description provided for @diaryCatalogVitLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitaminas'**
  String get diaryCatalogVitLabel;

  /// No description provided for @diaryCatalogVitPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou as vitaminas?'**
  String get diaryCatalogVitPrompt;

  /// No description provided for @diaryCatalogAcordouLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como acordou'**
  String get diaryCatalogAcordouLabel;

  /// No description provided for @diaryCatalogAcordouPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como acordou?'**
  String get diaryCatalogAcordouPrompt;

  /// No description provided for @diaryCatalogHumorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Humor'**
  String get diaryCatalogHumorLabel;

  /// No description provided for @diaryCatalogHumorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como está o humor?'**
  String get diaryCatalogHumorPrompt;

  /// No description provided for @diaryCatalogEnergiaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Disposição'**
  String get diaryCatalogEnergiaLabel;

  /// No description provided for @diaryCatalogEnergiaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como está a disposição?'**
  String get diaryCatalogEnergiaPrompt;

  /// No description provided for @diaryCatalogEstresseLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estresse'**
  String get diaryCatalogEstresseLabel;

  /// No description provided for @diaryCatalogEstressePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quanto estresse hoje?'**
  String get diaryCatalogEstressePrompt;

  /// No description provided for @diaryCatalogCafeMLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café da manhã'**
  String get diaryCatalogCafeMLabel;

  /// No description provided for @diaryCatalogCafeMPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogCafeMPrompt;

  /// No description provided for @diaryCatalogLancheMLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lanche da manhã'**
  String get diaryCatalogLancheMLabel;

  /// No description provided for @diaryCatalogLancheMPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogLancheMPrompt;

  /// No description provided for @diaryCatalogAlmocoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Almoço'**
  String get diaryCatalogAlmocoLabel;

  /// No description provided for @diaryCatalogAlmocoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogAlmocoPrompt;

  /// No description provided for @diaryCatalogLancheTLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lanche da tarde'**
  String get diaryCatalogLancheTLabel;

  /// No description provided for @diaryCatalogLancheTPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogLancheTPrompt;

  /// No description provided for @diaryCatalogJantarRLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantar'**
  String get diaryCatalogJantarRLabel;

  /// No description provided for @diaryCatalogJantarRPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogJantarRPrompt;

  /// No description provided for @diaryCatalogCeiaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ceia'**
  String get diaryCatalogCeiaLabel;

  /// No description provided for @diaryCatalogCeiaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogCeiaPrompt;

  /// No description provided for @diaryCatalogWheyLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Whey'**
  String get diaryCatalogWheyLabel;

  /// No description provided for @diaryCatalogWheyPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryCatalogWheyPrompt;

  /// No description provided for @diaryCatalogGripeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinal de gripe'**
  String get diaryCatalogGripeLabel;

  /// No description provided for @diaryCatalogGripePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu sinal de gripe?'**
  String get diaryCatalogGripePrompt;

  /// No description provided for @diaryCatalogCAguaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Água'**
  String get diaryCatalogCAguaLabel;

  /// No description provided for @diaryCatalogCAguaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebeu água suficiente?'**
  String get diaryCatalogCAguaPrompt;

  /// No description provided for @diaryCatalogCExpressoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café expresso'**
  String get diaryCatalogCExpressoLabel;

  /// No description provided for @diaryCatalogCExpressoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou expresso?'**
  String get diaryCatalogCExpressoPrompt;

  /// No description provided for @diaryCatalogCCafeleiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café com leite'**
  String get diaryCatalogCCafeleiteLabel;

  /// No description provided for @diaryCatalogCCafeleitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café com leite?'**
  String get diaryCatalogCCafeleitePrompt;

  /// No description provided for @diaryCatalogCChaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Chá'**
  String get diaryCatalogCChaLabel;

  /// No description provided for @diaryCatalogCChaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou chá?'**
  String get diaryCatalogCChaPrompt;

  /// No description provided for @diaryCatalogCChapretoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Chá preto ou mate'**
  String get diaryCatalogCChapretoLabel;

  /// No description provided for @diaryCatalogCChapretoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou chá preto ou mate (com cafeína)?'**
  String get diaryCatalogCChapretoPrompt;

  /// No description provided for @diaryCatalogCChimarraoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Chimarrão'**
  String get diaryCatalogCChimarraoLabel;

  /// No description provided for @diaryCatalogCChimarraoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou chimarrão?'**
  String get diaryCatalogCChimarraoPrompt;

  /// No description provided for @diaryCatalogCTerereLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tereré'**
  String get diaryCatalogCTerereLabel;

  /// No description provided for @diaryCatalogCTererePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou tereré?'**
  String get diaryCatalogCTererePrompt;

  /// No description provided for @diaryCatalogCEnergLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Energético'**
  String get diaryCatalogCEnergLabel;

  /// No description provided for @diaryCatalogCEnergPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou energético?'**
  String get diaryCatalogCEnergPrompt;

  /// No description provided for @diaryCatalogCSucoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suco natural'**
  String get diaryCatalogCSucoLabel;

  /// No description provided for @diaryCatalogCSucoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou suco natural?'**
  String get diaryCatalogCSucoPrompt;

  /// No description provided for @diaryCatalogCSucocxLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suco de caixinha'**
  String get diaryCatalogCSucocxLabel;

  /// No description provided for @diaryCatalogCSucocxPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou suco de caixinha ou em pó?'**
  String get diaryCatalogCSucocxPrompt;

  /// No description provided for @diaryCatalogCCocoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Água de coco'**
  String get diaryCatalogCCocoLabel;

  /// No description provided for @diaryCatalogCCocoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou água de coco?'**
  String get diaryCatalogCCocoPrompt;

  /// No description provided for @diaryCatalogCIsotLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Isotônico'**
  String get diaryCatalogCIsotLabel;

  /// No description provided for @diaryCatalogCIsotPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou isotônico?'**
  String get diaryCatalogCIsotPrompt;

  /// No description provided for @diaryCatalogCLeiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leite'**
  String get diaryCatalogCLeiteLabel;

  /// No description provided for @diaryCatalogCLeitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou leite?'**
  String get diaryCatalogCLeitePrompt;

  /// No description provided for @diaryCatalogCVegetalLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebida vegetal'**
  String get diaryCatalogCVegetalLabel;

  /// No description provided for @diaryCatalogCVegetalPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou leite vegetal?'**
  String get diaryCatalogCVegetalPrompt;

  /// No description provided for @diaryCatalogCKombuchaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Kombucha'**
  String get diaryCatalogCKombuchaLabel;

  /// No description provided for @diaryCatalogCKombuchaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou kombucha?'**
  String get diaryCatalogCKombuchaPrompt;

  /// No description provided for @diaryCatalogCCervejaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cerveja'**
  String get diaryCatalogCCervejaLabel;

  /// No description provided for @diaryCatalogCCervejaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cerveja?'**
  String get diaryCatalogCCervejaPrompt;

  /// No description provided for @diaryCatalogCVinhoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vinho'**
  String get diaryCatalogCVinhoLabel;

  /// No description provided for @diaryCatalogCVinhoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vinho?'**
  String get diaryCatalogCVinhoPrompt;

  /// No description provided for @diaryCatalogCCaipirinhaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caipirinha'**
  String get diaryCatalogCCaipirinhaLabel;

  /// No description provided for @diaryCatalogCCaipirinhaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou caipirinha?'**
  String get diaryCatalogCCaipirinhaPrompt;

  /// No description provided for @diaryCatalogCCachacaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cachaça'**
  String get diaryCatalogCCachacaLabel;

  /// No description provided for @diaryCatalogCCachacaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cachaça?'**
  String get diaryCatalogCCachacaPrompt;

  /// No description provided for @diaryCatalogCDestiladoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Destilado'**
  String get diaryCatalogCDestiladoLabel;

  /// No description provided for @diaryCatalogCDestiladoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vodka, whisky ou gin?'**
  String get diaryCatalogCDestiladoPrompt;

  /// No description provided for @diaryCatalogCDrinksLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Drinks'**
  String get diaryCatalogCDrinksLabel;

  /// No description provided for @diaryCatalogCDrinksPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou drinks?'**
  String get diaryCatalogCDrinksPrompt;

  /// No description provided for @diaryCatalogCAlctardeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Álcool à noite'**
  String get diaryCatalogCAlctardeLabel;

  /// No description provided for @diaryCatalogCAlctardePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebeu perto da hora de dormir?'**
  String get diaryCatalogCAlctardePrompt;

  /// No description provided for @diaryCatalogCRessacaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ressaca'**
  String get diaryCatalogCRessacaLabel;

  /// No description provided for @diaryCatalogCRessacaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou de ressaca?'**
  String get diaryCatalogCRessacaPrompt;

  /// No description provided for @diaryCatalogCAguagasLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Água com gás'**
  String get diaryCatalogCAguagasLabel;

  /// No description provided for @diaryCatalogCAguagasPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou água com gás?'**
  String get diaryCatalogCAguagasPrompt;

  /// No description provided for @diaryCatalogCChaverdeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Chá verde'**
  String get diaryCatalogCChaverdeLabel;

  /// No description provided for @diaryCatalogCChaverdePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou chá verde?'**
  String get diaryCatalogCChaverdePrompt;

  /// No description provided for @diaryCatalogCCamomilaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Chá calmante'**
  String get diaryCatalogCCamomilaLabel;

  /// No description provided for @diaryCatalogCCamomilaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou chá de camomila, erva-cidreira ou melissa?'**
  String get diaryCatalogCCamomilaPrompt;

  /// No description provided for @diaryCatalogCDescafLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café descafeinado'**
  String get diaryCatalogCDescafLabel;

  /// No description provided for @diaryCatalogCDescafPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café descafeinado?'**
  String get diaryCatalogCDescafPrompt;

  /// No description provided for @diaryCatalogCSmoothieLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina ou smoothie'**
  String get diaryCatalogCSmoothieLabel;

  /// No description provided for @diaryCatalogCSmoothiePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vitamina de frutas?'**
  String get diaryCatalogCSmoothiePrompt;

  /// No description provided for @diaryCatalogCShakeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Shake de proteína'**
  String get diaryCatalogCShakeLabel;

  /// No description provided for @diaryCatalogCShakePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou shake de proteína?'**
  String get diaryCatalogCShakePrompt;

  /// No description provided for @diaryCatalogCCaldocanaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caldo de cana'**
  String get diaryCatalogCCaldocanaLabel;

  /// No description provided for @diaryCatalogCCaldocanaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou caldo de cana?'**
  String get diaryCatalogCCaldocanaPrompt;

  /// No description provided for @diaryCatalogCAchocLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Achocolatado'**
  String get diaryCatalogCAchocLabel;

  /// No description provided for @diaryCatalogCAchocPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou achocolatado?'**
  String get diaryCatalogCAchocPrompt;

  /// No description provided for @diaryCatalogCSemalcLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cerveja sem álcool'**
  String get diaryCatalogCSemalcLabel;

  /// No description provided for @diaryCatalogCSemalcPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cerveja sem álcool?'**
  String get diaryCatalogCSemalcPrompt;

  /// No description provided for @diaryCatalogCBebquenteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebida quente à noite'**
  String get diaryCatalogCBebquenteLabel;

  /// No description provided for @diaryCatalogCBebquentePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou algo quente antes de dormir?'**
  String get diaryCatalogCBebquentePrompt;

  /// No description provided for @diaryCatalogCAguamanhaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Água ao acordar'**
  String get diaryCatalogCAguamanhaLabel;

  /// No description provided for @diaryCatalogCAguamanhaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebeu água logo ao acordar?'**
  String get diaryCatalogCAguamanhaPrompt;

  /// No description provided for @diaryCatalogCCafemLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café da manhã'**
  String get diaryCatalogCCafemLabel;

  /// No description provided for @diaryCatalogCCafemPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café da manhã?'**
  String get diaryCatalogCCafemPrompt;

  /// No description provided for @diaryCatalogCCafemanhaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café da manhã'**
  String get diaryCatalogCCafemanhaLabel;

  /// No description provided for @diaryCatalogCCafemanhaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café da manhã?'**
  String get diaryCatalogCCafemanhaPrompt;

  /// No description provided for @diaryCatalogCAlmLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Almoço'**
  String get diaryCatalogCAlmLabel;

  /// No description provided for @diaryCatalogCAlmPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Almoçou?'**
  String get diaryCatalogCAlmPrompt;

  /// No description provided for @diaryCatalogCJantarLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantar'**
  String get diaryCatalogCJantarLabel;

  /// No description provided for @diaryCatalogCJantarPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantou?'**
  String get diaryCatalogCJantarPrompt;

  /// No description provided for @diaryCatalogCLancheLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lanche da tarde'**
  String get diaryCatalogCLancheLabel;

  /// No description provided for @diaryCatalogCLanchePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez lanche da tarde?'**
  String get diaryCatalogCLanchePrompt;

  /// No description provided for @diaryCatalogCBeliscouLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Beliscou'**
  String get diaryCatalogCBeliscouLabel;

  /// No description provided for @diaryCatalogCBeliscouPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Beliscou entre as refeições?'**
  String get diaryCatalogCBeliscouPrompt;

  /// No description provided for @diaryCatalogCPularefLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulou refeição'**
  String get diaryCatalogCPularefLabel;

  /// No description provided for @diaryCatalogCPularefPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulou alguma refeição?'**
  String get diaryCatalogCPularefPrompt;

  /// No description provided for @diaryCatalogCTardeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu tarde'**
  String get diaryCatalogCTardeLabel;

  /// No description provided for @diaryCatalogCTardePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu perto da hora de dormir?'**
  String get diaryCatalogCTardePrompt;

  /// No description provided for @diaryCatalogCJejumLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jejum'**
  String get diaryCatalogCJejumLabel;

  /// No description provided for @diaryCatalogCJejumPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez jejum intermitente?'**
  String get diaryCatalogCJejumPrompt;

  /// No description provided for @diaryCatalogCComeudemaisLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu demais'**
  String get diaryCatalogCComeudemaisLabel;

  /// No description provided for @diaryCatalogCComeudemaisPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu além do ponto?'**
  String get diaryCatalogCComeudemaisPrompt;

  /// No description provided for @diaryCatalogCPesadaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refeição pesada'**
  String get diaryCatalogCPesadaLabel;

  /// No description provided for @diaryCatalogCPesadaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez uma refeição pesada?'**
  String get diaryCatalogCPesadaPrompt;

  /// No description provided for @diaryCatalogCProtLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Proteína'**
  String get diaryCatalogCProtLabel;

  /// No description provided for @diaryCatalogCProtPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bateu a proteína do dia?'**
  String get diaryCatalogCProtPrompt;

  /// No description provided for @diaryCatalogCCaseiraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comida caseira'**
  String get diaryCatalogCCaseiraLabel;

  /// No description provided for @diaryCatalogCCaseiraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu comida feita em casa?'**
  String get diaryCatalogCCaseiraPrompt;

  /// No description provided for @diaryCatalogCMarmitaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marmita'**
  String get diaryCatalogCMarmitaLabel;

  /// No description provided for @diaryCatalogCMarmitaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levou marmita?'**
  String get diaryCatalogCMarmitaPrompt;

  /// No description provided for @diaryCatalogCForaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu fora'**
  String get diaryCatalogCForaLabel;

  /// No description provided for @diaryCatalogCForaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu em restaurante?'**
  String get diaryCatalogCForaPrompt;

  /// No description provided for @diaryCatalogCDeliveryLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Delivery'**
  String get diaryCatalogCDeliveryLabel;

  /// No description provided for @diaryCatalogCDeliveryPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pediu comida por aplicativo?'**
  String get diaryCatalogCDeliveryPrompt;

  /// No description provided for @diaryCatalogCFastfoodLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fast food'**
  String get diaryCatalogCFastfoodLabel;

  /// No description provided for @diaryCatalogCFastfoodPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu fast food?'**
  String get diaryCatalogCFastfoodPrompt;

  /// No description provided for @diaryCatalogCPizzaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pizza'**
  String get diaryCatalogCPizzaLabel;

  /// No description provided for @diaryCatalogCPizzaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu pizza?'**
  String get diaryCatalogCPizzaPrompt;

  /// No description provided for @diaryCatalogCProcLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem processados'**
  String get diaryCatalogCProcLabel;

  /// No description provided for @diaryCatalogCProcPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Evitou ultraprocessados?'**
  String get diaryCatalogCProcPrompt;

  /// No description provided for @diaryCatalogCSalgLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salgadinho'**
  String get diaryCatalogCSalgLabel;

  /// No description provided for @diaryCatalogCSalgPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu salgadinho ou biscoito recheado?'**
  String get diaryCatalogCSalgPrompt;

  /// No description provided for @diaryCatalogCFritoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fritura'**
  String get diaryCatalogCFritoLabel;

  /// No description provided for @diaryCatalogCFritoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu fritura?'**
  String get diaryCatalogCFritoPrompt;

  /// No description provided for @diaryCatalogCPastelLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pastel ou coxinha'**
  String get diaryCatalogCPastelLabel;

  /// No description provided for @diaryCatalogCPastelPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu pastel, coxinha ou salgado frito?'**
  String get diaryCatalogCPastelPrompt;

  /// No description provided for @diaryCatalogCChocoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Chocolate'**
  String get diaryCatalogCChocoLabel;

  /// No description provided for @diaryCatalogCChocoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu chocolate?'**
  String get diaryCatalogCChocoPrompt;

  /// No description provided for @diaryCatalogCSorveteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sorvete'**
  String get diaryCatalogCSorveteLabel;

  /// No description provided for @diaryCatalogCSorvetePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou sorvete?'**
  String get diaryCatalogCSorvetePrompt;

  /// No description provided for @diaryCatalogCBrigadeiroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Brigadeiro ou bolo'**
  String get diaryCatalogCBrigadeiroLabel;

  /// No description provided for @diaryCatalogCBrigadeiroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu brigadeiro ou bolo?'**
  String get diaryCatalogCBrigadeiroPrompt;

  /// No description provided for @diaryCatalogCFrutaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frutas'**
  String get diaryCatalogCFrutaLabel;

  /// No description provided for @diaryCatalogCFrutaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu frutas?'**
  String get diaryCatalogCFrutaPrompt;

  /// No description provided for @diaryCatalogCVerduraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salada e verduras'**
  String get diaryCatalogCVerduraLabel;

  /// No description provided for @diaryCatalogCVerduraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu salada ou verduras?'**
  String get diaryCatalogCVerduraPrompt;

  /// No description provided for @diaryCatalogCLegumeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Legumes'**
  String get diaryCatalogCLegumeLabel;

  /// No description provided for @diaryCatalogCLegumePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu legumes?'**
  String get diaryCatalogCLegumePrompt;

  /// No description provided for @diaryCatalogCFibraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fibras'**
  String get diaryCatalogCFibraLabel;

  /// No description provided for @diaryCatalogCFibraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu fibras?'**
  String get diaryCatalogCFibraPrompt;

  /// No description provided for @diaryCatalogCFeijaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feijão'**
  String get diaryCatalogCFeijaoLabel;

  /// No description provided for @diaryCatalogCFeijaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu feijão?'**
  String get diaryCatalogCFeijaoPrompt;

  /// No description provided for @diaryCatalogCArrozLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Arroz integral'**
  String get diaryCatalogCArrozLabel;

  /// No description provided for @diaryCatalogCArrozPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu arroz integral?'**
  String get diaryCatalogCArrozPrompt;

  /// No description provided for @diaryCatalogCOvoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovos'**
  String get diaryCatalogCOvoLabel;

  /// No description provided for @diaryCatalogCOvoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu ovos?'**
  String get diaryCatalogCOvoPrompt;

  /// No description provided for @diaryCatalogCCarnevLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carne vermelha'**
  String get diaryCatalogCCarnevLabel;

  /// No description provided for @diaryCatalogCCarnevPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu carne vermelha?'**
  String get diaryCatalogCCarnevPrompt;

  /// No description provided for @diaryCatalogCFrangoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frango'**
  String get diaryCatalogCFrangoLabel;

  /// No description provided for @diaryCatalogCFrangoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu frango?'**
  String get diaryCatalogCFrangoPrompt;

  /// No description provided for @diaryCatalogCPeixeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Peixe'**
  String get diaryCatalogCPeixeLabel;

  /// No description provided for @diaryCatalogCPeixePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu peixe?'**
  String get diaryCatalogCPeixePrompt;

  /// No description provided for @diaryCatalogCEmbutLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Embutidos'**
  String get diaryCatalogCEmbutLabel;

  /// No description provided for @diaryCatalogCEmbutPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu presunto, salsicha ou linguiça?'**
  String get diaryCatalogCEmbutPrompt;

  /// No description provided for @diaryCatalogCChurrascoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Churrasco'**
  String get diaryCatalogCChurrascoLabel;

  /// No description provided for @diaryCatalogCChurrascoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu churrasco?'**
  String get diaryCatalogCChurrascoPrompt;

  /// No description provided for @diaryCatalogCFeijoadaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feijoada'**
  String get diaryCatalogCFeijoadaLabel;

  /// No description provided for @diaryCatalogCFeijoadaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu feijoada?'**
  String get diaryCatalogCFeijoadaPrompt;

  /// No description provided for @diaryCatalogCAcaiLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Açaí'**
  String get diaryCatalogCAcaiLabel;

  /// No description provided for @diaryCatalogCAcaiPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou açaí?'**
  String get diaryCatalogCAcaiPrompt;

  /// No description provided for @diaryCatalogCTapiocaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tapioca ou cuscuz'**
  String get diaryCatalogCTapiocaLabel;

  /// No description provided for @diaryCatalogCTapiocaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu tapioca ou cuscuz?'**
  String get diaryCatalogCTapiocaPrompt;

  /// No description provided for @diaryCatalogCPaoqueijoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pão de queijo'**
  String get diaryCatalogCPaoqueijoLabel;

  /// No description provided for @diaryCatalogCPaoqueijoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu pão de queijo?'**
  String get diaryCatalogCPaoqueijoPrompt;

  /// No description provided for @diaryCatalogCPaobrancoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pão branco'**
  String get diaryCatalogCPaobrancoLabel;

  /// No description provided for @diaryCatalogCPaobrancoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu pão francês ou pão branco?'**
  String get diaryCatalogCPaobrancoPrompt;

  /// No description provided for @diaryCatalogCMacarraoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Massa'**
  String get diaryCatalogCMacarraoLabel;

  /// No description provided for @diaryCatalogCMacarraoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu macarrão ou massa?'**
  String get diaryCatalogCMacarraoPrompt;

  /// No description provided for @diaryCatalogCLatLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem laticínios'**
  String get diaryCatalogCLatLabel;

  /// No description provided for @diaryCatalogCLatPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou sem leite e derivados?'**
  String get diaryCatalogCLatPrompt;

  /// No description provided for @diaryCatalogCGlutenLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem glúten'**
  String get diaryCatalogCGlutenLabel;

  /// No description provided for @diaryCatalogCGlutenPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou sem glúten?'**
  String get diaryCatalogCGlutenPrompt;

  /// No description provided for @diaryCatalogCVeganoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem carne'**
  String get diaryCatalogCVeganoLabel;

  /// No description provided for @diaryCatalogCVeganoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou sem carne no dia?'**
  String get diaryCatalogCVeganoPrompt;

  /// No description provided for @diaryCatalogCCarboLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pouco carboidrato'**
  String get diaryCatalogCCarboLabel;

  /// No description provided for @diaryCatalogCCarboPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu pouco carboidrato?'**
  String get diaryCatalogCCarboPrompt;

  /// No description provided for @diaryCatalogCApimentadaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comida apimentada'**
  String get diaryCatalogCApimentadaLabel;

  /// No description provided for @diaryCatalogCApimentadaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu comida apimentada?'**
  String get diaryCatalogCApimentadaPrompt;

  /// No description provided for @diaryCatalogCSalLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito sal'**
  String get diaryCatalogCSalLabel;

  /// No description provided for @diaryCatalogCSalPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu comida muito salgada?'**
  String get diaryCatalogCSalPrompt;

  /// No description provided for @diaryCatalogCAdocanteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adoçante'**
  String get diaryCatalogCAdocanteLabel;

  /// No description provided for @diaryCatalogCAdocantePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou adoçante?'**
  String get diaryCatalogCAdocantePrompt;

  /// No description provided for @diaryCatalogCProtcafeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Proteína no café'**
  String get diaryCatalogCProtcafeLabel;

  /// No description provided for @diaryCatalogCProtcafePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu proteína no café da manhã?'**
  String get diaryCatalogCProtcafePrompt;

  /// No description provided for @diaryCatalogCCarbonoiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carboidrato à noite'**
  String get diaryCatalogCCarbonoiteLabel;

  /// No description provided for @diaryCatalogCCarbonoitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu carboidrato no jantar?'**
  String get diaryCatalogCCarbonoitePrompt;

  /// No description provided for @diaryCatalogCJantarleveLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantar leve'**
  String get diaryCatalogCJantarleveLabel;

  /// No description provided for @diaryCatalogCJantarlevePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jantou leve?'**
  String get diaryCatalogCJantarlevePrompt;

  /// No description provided for @diaryCatalogCAveiaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aveia'**
  String get diaryCatalogCAveiaLabel;

  /// No description provided for @diaryCatalogCAveiaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu aveia?'**
  String get diaryCatalogCAveiaPrompt;

  /// No description provided for @diaryCatalogCIogurteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Iogurte'**
  String get diaryCatalogCIogurteLabel;

  /// No description provided for @diaryCatalogCIogurtePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu iogurte?'**
  String get diaryCatalogCIogurtePrompt;

  /// No description provided for @diaryCatalogCQueijoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Queijo'**
  String get diaryCatalogCQueijoLabel;

  /// No description provided for @diaryCatalogCQueijoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu queijo?'**
  String get diaryCatalogCQueijoPrompt;

  /// No description provided for @diaryCatalogCCastanhaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Castanhas'**
  String get diaryCatalogCCastanhaLabel;

  /// No description provided for @diaryCatalogCCastanhaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu castanhas ou nozes?'**
  String get diaryCatalogCCastanhaPrompt;

  /// No description provided for @diaryCatalogCAbacateLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abacate'**
  String get diaryCatalogCAbacateLabel;

  /// No description provided for @diaryCatalogCAbacatePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu abacate?'**
  String get diaryCatalogCAbacatePrompt;

  /// No description provided for @diaryCatalogCTubercLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Batata-doce ou mandioca'**
  String get diaryCatalogCTubercLabel;

  /// No description provided for @diaryCatalogCTubercPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu batata-doce, mandioca ou inhame?'**
  String get diaryCatalogCTubercPrompt;

  /// No description provided for @diaryCatalogCSopaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sopa'**
  String get diaryCatalogCSopaLabel;

  /// No description provided for @diaryCatalogCSopaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou sopa?'**
  String get diaryCatalogCSopaPrompt;

  /// No description provided for @diaryCatalogCJaponesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comida japonesa'**
  String get diaryCatalogCJaponesLabel;

  /// No description provided for @diaryCatalogCJaponesPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu comida japonesa?'**
  String get diaryCatalogCJaponesPrompt;

  /// No description provided for @diaryCatalogCHamburguerLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hambúrguer'**
  String get diaryCatalogCHamburguerLabel;

  /// No description provided for @diaryCatalogCHamburguerPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu hambúrguer?'**
  String get diaryCatalogCHamburguerPrompt;

  /// No description provided for @diaryCatalogCCongeladoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comida congelada'**
  String get diaryCatalogCCongeladoLabel;

  /// No description provided for @diaryCatalogCCongeladoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu comida pronta congelada?'**
  String get diaryCatalogCCongeladoPrompt;

  /// No description provided for @diaryCatalogCSobremesaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sobremesa'**
  String get diaryCatalogCSobremesaLabel;

  /// No description provided for @diaryCatalogCSobremesaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu sobremesa?'**
  String get diaryCatalogCSobremesaPrompt;

  /// No description provided for @diaryCatalogCRapidoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu rápido'**
  String get diaryCatalogCRapidoLabel;

  /// No description provided for @diaryCatalogCRapidoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu com pressa?'**
  String get diaryCatalogCRapidoPrompt;

  /// No description provided for @diaryCatalogCTela2Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu vendo tela'**
  String get diaryCatalogCTela2Label;

  /// No description provided for @diaryCatalogCTela2Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu assistindo TV ou celular?'**
  String get diaryCatalogCTela2Prompt;

  /// No description provided for @diaryCatalogCEmfamiliaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refeição em família'**
  String get diaryCatalogCEmfamiliaLabel;

  /// No description provided for @diaryCatalogCEmfamiliaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comeu junto com a família?'**
  String get diaryCatalogCEmfamiliaPrompt;

  /// No description provided for @diaryCatalogCCozinhouLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cozinhou'**
  String get diaryCatalogCCozinhouLabel;

  /// No description provided for @diaryCatalogCCozinhouPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cozinhou a própria comida?'**
  String get diaryCatalogCCozinhouPrompt;

  /// No description provided for @diaryCatalogCLivreLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refeição livre'**
  String get diaryCatalogCLivreLabel;

  /// No description provided for @diaryCatalogCLivrePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez uma refeição livre?'**
  String get diaryCatalogCLivrePrompt;

  /// No description provided for @diaryCatalogCFomeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou fome'**
  String get diaryCatalogCFomeLabel;

  /// No description provided for @diaryCatalogCFomePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou muitas horas sem comer?'**
  String get diaryCatalogCFomePrompt;

  /// No description provided for @diaryCatalogCCabecaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cabeça'**
  String get diaryCatalogCCabecaLabel;

  /// No description provided for @diaryCatalogCCabecaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como está sua cabeça?'**
  String get diaryCatalogCCabecaPrompt;

  /// No description provided for @diaryCatalogCDisposicaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Disposição'**
  String get diaryCatalogCDisposicaoLabel;

  /// No description provided for @diaryCatalogCDisposicaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como está sua disposição?'**
  String get diaryCatalogCDisposicaoPrompt;

  /// No description provided for @diaryCatalogCAnsLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ansiedade'**
  String get diaryCatalogCAnsLabel;

  /// No description provided for @diaryCatalogCAnsPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu nervoso ou ansioso?'**
  String get diaryCatalogCAnsPrompt;

  /// No description provided for @diaryCatalogCEstresLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estresse'**
  String get diaryCatalogCEstresLabel;

  /// No description provided for @diaryCatalogCEstresPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um dia estressante?'**
  String get diaryCatalogCEstresPrompt;

  /// No description provided for @diaryCatalogCHumorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bom humor'**
  String get diaryCatalogCHumorLabel;

  /// No description provided for @diaryCatalogCHumorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um dia de bom humor?'**
  String get diaryCatalogCHumorPrompt;

  /// No description provided for @diaryCatalogCIrritLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Irritação'**
  String get diaryCatalogCIrritLabel;

  /// No description provided for @diaryCatalogCIrritPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu irritado?'**
  String get diaryCatalogCIrritPrompt;

  /// No description provided for @diaryCatalogCTristeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tristeza'**
  String get diaryCatalogCTristeLabel;

  /// No description provided for @diaryCatalogCTristePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu triste?'**
  String get diaryCatalogCTristePrompt;

  /// No description provided for @diaryCatalogCDesanimoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desânimo'**
  String get diaryCatalogCDesanimoLabel;

  /// No description provided for @diaryCatalogCDesanimoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu sem energia ou desanimado?'**
  String get diaryCatalogCDesanimoPrompt;

  /// No description provided for @diaryCatalogCMotivLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Motivação'**
  String get diaryCatalogCMotivLabel;

  /// No description provided for @diaryCatalogCMotivPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu motivado?'**
  String get diaryCatalogCMotivPrompt;

  /// No description provided for @diaryCatalogCFocoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foco'**
  String get diaryCatalogCFocoLabel;

  /// No description provided for @diaryCatalogCFocoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conseguiu se concentrar bem?'**
  String get diaryCatalogCFocoPrompt;

  /// No description provided for @diaryCatalogCProdLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Produtivo'**
  String get diaryCatalogCProdLabel;

  /// No description provided for @diaryCatalogCProdPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um dia produtivo?'**
  String get diaryCatalogCProdPrompt;

  /// No description provided for @diaryCatalogCSobrecLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sobrecarga'**
  String get diaryCatalogCSobrecLabel;

  /// No description provided for @diaryCatalogCSobrecPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu sobrecarregado?'**
  String get diaryCatalogCSobrecPrompt;

  /// No description provided for @diaryCatalogCPreocLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Preocupação'**
  String get diaryCatalogCPreocLabel;

  /// No description provided for @diaryCatalogCPreocPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou preocupado com algo?'**
  String get diaryCatalogCPreocPrompt;

  /// No description provided for @diaryCatalogCDinheiroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dinheiro'**
  String get diaryCatalogCDinheiroLabel;

  /// No description provided for @diaryCatalogCDinheiroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se preocupou com dinheiro?'**
  String get diaryCatalogCDinheiroPrompt;

  /// No description provided for @diaryCatalogCConflitoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Discussão'**
  String get diaryCatalogCConflitoLabel;

  /// No description provided for @diaryCatalogCConflitoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve alguma discussão?'**
  String get diaryCatalogCConflitoPrompt;

  /// No description provided for @diaryCatalogCSozinhoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Solidão'**
  String get diaryCatalogCSozinhoLabel;

  /// No description provided for @diaryCatalogCSozinhoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu sozinho?'**
  String get diaryCatalogCSozinhoPrompt;

  /// No description provided for @diaryCatalogCRisadaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Risadas'**
  String get diaryCatalogCRisadaLabel;

  /// No description provided for @diaryCatalogCRisadaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deu boas risadas?'**
  String get diaryCatalogCRisadaPrompt;

  /// No description provided for @diaryCatalogCGratLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gratidão'**
  String get diaryCatalogCGratLabel;

  /// No description provided for @diaryCatalogCGratPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pensou ou escreveu sobre gratidão?'**
  String get diaryCatalogCGratPrompt;

  /// No description provided for @diaryCatalogCMeditLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meditação'**
  String get diaryCatalogCMeditLabel;

  /// No description provided for @diaryCatalogCMeditPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meditou?'**
  String get diaryCatalogCMeditPrompt;

  /// No description provided for @diaryCatalogCTerapiaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Terapia'**
  String get diaryCatalogCTerapiaLabel;

  /// No description provided for @diaryCatalogCTerapiaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve sessão de terapia?'**
  String get diaryCatalogCTerapiaPrompt;

  /// No description provided for @diaryCatalogCFeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Oração ou fé'**
  String get diaryCatalogCFeLabel;

  /// No description provided for @diaryCatalogCFePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rezou, orou ou foi à igreja?'**
  String get diaryCatalogCFePrompt;

  /// No description provided for @diaryCatalogCEscritaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escreveu'**
  String get diaryCatalogCEscritaLabel;

  /// No description provided for @diaryCatalogCEscritaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escreveu num diário?'**
  String get diaryCatalogCEscritaPrompt;

  /// No description provided for @diaryCatalogCLeituraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leitura'**
  String get diaryCatalogCLeituraLabel;

  /// No description provided for @diaryCatalogCLeituraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leu um livro?'**
  String get diaryCatalogCLeituraPrompt;

  /// No description provided for @diaryCatalogCHobbyLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hobby'**
  String get diaryCatalogCHobbyLabel;

  /// No description provided for @diaryCatalogCHobbyPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez algo que gosta só por prazer?'**
  String get diaryCatalogCHobbyPrompt;

  /// No description provided for @diaryCatalogCMusicaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Música'**
  String get diaryCatalogCMusicaLabel;

  /// No description provided for @diaryCatalogCMusicaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ouviu ou tocou música?'**
  String get diaryCatalogCMusicaPrompt;

  /// No description provided for @diaryCatalogCSocialLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Amigos'**
  String get diaryCatalogCSocialLabel;

  /// No description provided for @diaryCatalogCSocialPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encontrou amigos?'**
  String get diaryCatalogCSocialPrompt;

  /// No description provided for @diaryCatalogCFamiliaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Família'**
  String get diaryCatalogCFamiliaLabel;

  /// No description provided for @diaryCatalogCFamiliaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou tempo com a família?'**
  String get diaryCatalogCFamiliaPrompt;

  /// No description provided for @diaryCatalogCNaturezaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Natureza'**
  String get diaryCatalogCNaturezaLabel;

  /// No description provided for @diaryCatalogCNaturezaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou tempo na natureza?'**
  String get diaryCatalogCNaturezaPrompt;

  /// No description provided for @diaryCatalogCRedesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Redes sociais'**
  String get diaryCatalogCRedesLabel;

  /// No description provided for @diaryCatalogCRedesPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou muito tempo nas redes sociais?'**
  String get diaryCatalogCRedesPrompt;

  /// No description provided for @diaryCatalogCNoticiasLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Notícias'**
  String get diaryCatalogCNoticiasLabel;

  /// No description provided for @diaryCatalogCNoticiasPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Consumiu muita notícia?'**
  String get diaryCatalogCNoticiasPrompt;

  /// No description provided for @diaryCatalogCDesconectLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desconectou'**
  String get diaryCatalogCDesconectLabel;

  /// No description provided for @diaryCatalogCDesconectPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou um tempo longe do celular?'**
  String get diaryCatalogCDesconectPrompt;

  /// No description provided for @diaryCatalogCTedioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tédio'**
  String get diaryCatalogCTedioLabel;

  /// No description provided for @diaryCatalogCTedioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu tédio?'**
  String get diaryCatalogCTedioPrompt;

  /// No description provided for @diaryCatalogCAceleradoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pensamento acelerado'**
  String get diaryCatalogCAceleradoLabel;

  /// No description provided for @diaryCatalogCAceleradoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou com a cabeça a mil?'**
  String get diaryCatalogCAceleradoPrompt;

  /// No description provided for @diaryCatalogCPanicoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Crise de ansiedade'**
  String get diaryCatalogCPanicoLabel;

  /// No description provided for @diaryCatalogCPanicoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve crise de ansiedade ou pânico?'**
  String get diaryCatalogCPanicoPrompt;

  /// No description provided for @diaryCatalogCLutoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Luto'**
  String get diaryCatalogCLutoLabel;

  /// No description provided for @diaryCatalogCLutoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está passando por um luto?'**
  String get diaryCatalogCLutoPrompt;

  /// No description provided for @diaryCatalogCAutoestLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Autoestima boa'**
  String get diaryCatalogCAutoestLabel;

  /// No description provided for @diaryCatalogCAutoestPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu bem consigo mesmo?'**
  String get diaryCatalogCAutoestPrompt;

  /// No description provided for @diaryCatalogCArlivreLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ar livre'**
  String get diaryCatalogCArlivreLabel;

  /// No description provided for @diaryCatalogCArlivrePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou tempo ao ar livre?'**
  String get diaryCatalogCArlivrePrompt;

  /// No description provided for @diaryCatalogCVoluntLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ajudou alguém'**
  String get diaryCatalogCVoluntLabel;

  /// No description provided for @diaryCatalogCVoluntPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez algo por alguém hoje?'**
  String get diaryCatalogCVoluntPrompt;

  /// No description provided for @diaryCatalogCAprendeuLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aprendeu algo'**
  String get diaryCatalogCAprendeuLabel;

  /// No description provided for @diaryCatalogCAprendeuPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aprendeu algo novo?'**
  String get diaryCatalogCAprendeuPrompt;

  /// No description provided for @diaryCatalogCConversaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conversa importante'**
  String get diaryCatalogCConversaLabel;

  /// No description provided for @diaryCatalogCConversaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve uma conversa difícil ou importante?'**
  String get diaryCatalogCConversaPrompt;

  /// No description provided for @diaryCatalogCSemtempoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem tempo para si'**
  String get diaryCatalogCSemtempoLabel;

  /// No description provided for @diaryCatalogCSemtempoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou sem nenhum tempo para você?'**
  String get diaryCatalogCSemtempoPrompt;

  /// No description provided for @diaryCatalogCCalmaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia tranquilo'**
  String get diaryCatalogCCalmaLabel;

  /// No description provided for @diaryCatalogCCalmaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um dia tranquilo?'**
  String get diaryCatalogCCalmaPrompt;

  /// No description provided for @diaryCatalogCHomeoffLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Home office'**
  String get diaryCatalogCHomeoffLabel;

  /// No description provided for @diaryCatalogCHomeoffPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalhou de casa?'**
  String get diaryCatalogCHomeoffPrompt;

  /// No description provided for @diaryCatalogCPresencialLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalho presencial'**
  String get diaryCatalogCPresencialLabel;

  /// No description provided for @diaryCatalogCPresencialPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalhou no escritório?'**
  String get diaryCatalogCPresencialPrompt;

  /// No description provided for @diaryCatalogCLongoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Expediente longo'**
  String get diaryCatalogCLongoLabel;

  /// No description provided for @diaryCatalogCLongoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalhou mais de 10 horas?'**
  String get diaryCatalogCLongoPrompt;

  /// No description provided for @diaryCatalogCReuniaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reunião à noite'**
  String get diaryCatalogCReuniaoLabel;

  /// No description provided for @diaryCatalogCReuniaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalhou ou fez reunião à noite?'**
  String get diaryCatalogCReuniaoPrompt;

  /// No description provided for @diaryCatalogCPlantaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Plantão'**
  String get diaryCatalogCPlantaoLabel;

  /// No description provided for @diaryCatalogCPlantaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalhou de madrugada ou de plantão?'**
  String get diaryCatalogCPlantaoPrompt;

  /// No description provided for @diaryCatalogCTransitoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trânsito'**
  String get diaryCatalogCTransitoLabel;

  /// No description provided for @diaryCatalogCTransitoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou muito trânsito?'**
  String get diaryCatalogCTransitoPrompt;

  /// No description provided for @diaryCatalogCDirigiuLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dirigiu muito'**
  String get diaryCatalogCDirigiuLabel;

  /// No description provided for @diaryCatalogCDirigiuPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dirigiu por mais de 1 hora?'**
  String get diaryCatalogCDirigiuPrompt;

  /// No description provided for @diaryCatalogCOnibusLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Transporte público'**
  String get diaryCatalogCOnibusLabel;

  /// No description provided for @diaryCatalogCOnibusPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou ônibus ou metrô lotado?'**
  String get diaryCatalogCOnibusPrompt;

  /// No description provided for @diaryCatalogCSentadoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito sentado'**
  String get diaryCatalogCSentadoLabel;

  /// No description provided for @diaryCatalogCSentadoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou o dia muito sentado?'**
  String get diaryCatalogCSentadoPrompt;

  /// No description provided for @diaryCatalogCEmpeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em pé'**
  String get diaryCatalogCEmpeLabel;

  /// No description provided for @diaryCatalogCEmpePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou muito tempo em pé?'**
  String get diaryCatalogCEmpePrompt;

  /// No description provided for @diaryCatalogCPassosLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caminhada'**
  String get diaryCatalogCPassosLabel;

  /// No description provided for @diaryCatalogCPassosPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caminhou mais de 30 minutos?'**
  String get diaryCatalogCPassosPrompt;

  /// No description provided for @diaryCatalogCEscadasLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escadas'**
  String get diaryCatalogCEscadasLabel;

  /// No description provided for @diaryCatalogCEscadasPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Subiu escadas?'**
  String get diaryCatalogCEscadasPrompt;

  /// No description provided for @diaryCatalogCCasa2Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tarefas de casa'**
  String get diaryCatalogCCasa2Label;

  /// No description provided for @diaryCatalogCCasa2Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez faxina ou tarefas pesadas de casa?'**
  String get diaryCatalogCCasa2Prompt;

  /// No description provided for @diaryCatalogCFilhosLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuidou de criança'**
  String get diaryCatalogCFilhosLabel;

  /// No description provided for @diaryCatalogCFilhosPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuidou de criança o dia todo?'**
  String get diaryCatalogCFilhosPrompt;

  /// No description provided for @diaryCatalogCPetsLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pet'**
  String get diaryCatalogCPetsLabel;

  /// No description provided for @diaryCatalogCPetsPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passeou ou brincou com o pet?'**
  String get diaryCatalogCPetsPrompt;

  /// No description provided for @diaryCatalogCViagemLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Viagem'**
  String get diaryCatalogCViagemLabel;

  /// No description provided for @diaryCatalogCViagemPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Viajou?'**
  String get diaryCatalogCViagemPrompt;

  /// No description provided for @diaryCatalogCVooLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Voo'**
  String get diaryCatalogCVooLabel;

  /// No description provided for @diaryCatalogCVooPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou avião?'**
  String get diaryCatalogCVooPrompt;

  /// No description provided for @diaryCatalogCFusoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fuso horário'**
  String get diaryCatalogCFusoLabel;

  /// No description provided for @diaryCatalogCFusoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mudou de fuso horário?'**
  String get diaryCatalogCFusoPrompt;

  /// No description provided for @diaryCatalogCPraiaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Praia'**
  String get diaryCatalogCPraiaLabel;

  /// No description provided for @diaryCatalogCPraiaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi à praia?'**
  String get diaryCatalogCPraiaPrompt;

  /// No description provided for @diaryCatalogCPiscinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Piscina'**
  String get diaryCatalogCPiscinaLabel;

  /// No description provided for @diaryCatalogCPiscinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrou na piscina?'**
  String get diaryCatalogCPiscinaPrompt;

  /// No description provided for @diaryCatalogCCalorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calor forte'**
  String get diaryCatalogCCalorLabel;

  /// No description provided for @diaryCatalogCCalorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou muito tempo no calor?'**
  String get diaryCatalogCCalorPrompt;

  /// No description provided for @diaryCatalogCFrioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frio'**
  String get diaryCatalogCFrioLabel;

  /// No description provided for @diaryCatalogCFrioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou frio?'**
  String get diaryCatalogCFrioPrompt;

  /// No description provided for @diaryCatalogCFestaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Festa ou balada'**
  String get diaryCatalogCFestaLabel;

  /// No description provided for @diaryCatalogCFestaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saiu à noite?'**
  String get diaryCatalogCFestaPrompt;

  /// No description provided for @diaryCatalogCShowLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Show'**
  String get diaryCatalogCShowLabel;

  /// No description provided for @diaryCatalogCShowPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi a um show ou evento?'**
  String get diaryCatalogCShowPrompt;

  /// No description provided for @diaryCatalogCFutebolLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Assistiu ao jogo'**
  String get diaryCatalogCFutebolLabel;

  /// No description provided for @diaryCatalogCFutebolPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Assistiu a jogo de futebol?'**
  String get diaryCatalogCFutebolPrompt;

  /// No description provided for @diaryCatalogCPeladaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pelada'**
  String get diaryCatalogCPeladaLabel;

  /// No description provided for @diaryCatalogCPeladaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jogou bola com os amigos?'**
  String get diaryCatalogCPeladaPrompt;

  /// No description provided for @diaryCatalogCGamesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Videogame'**
  String get diaryCatalogCGamesLabel;

  /// No description provided for @diaryCatalogCGamesPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jogou videogame?'**
  String get diaryCatalogCGamesPrompt;

  /// No description provided for @diaryCatalogCSerieLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Maratonou série'**
  String get diaryCatalogCSerieLabel;

  /// No description provided for @diaryCatalogCSeriePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou horas vendo série?'**
  String get diaryCatalogCSeriePrompt;

  /// No description provided for @diaryCatalogCSexoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atividade sexual'**
  String get diaryCatalogCSexoLabel;

  /// No description provided for @diaryCatalogCSexoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve atividade sexual?'**
  String get diaryCatalogCSexoPrompt;

  /// No description provided for @diaryCatalogCCigarLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cigarro'**
  String get diaryCatalogCCigarLabel;

  /// No description provided for @diaryCatalogCCigarPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fumou?'**
  String get diaryCatalogCCigarPrompt;

  /// No description provided for @diaryCatalogCVapeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vape'**
  String get diaryCatalogCVapeLabel;

  /// No description provided for @diaryCatalogCVapePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou vape ou pod?'**
  String get diaryCatalogCVapePrompt;

  /// No description provided for @diaryCatalogCNarguileLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Narguilé'**
  String get diaryCatalogCNarguileLabel;

  /// No description provided for @diaryCatalogCNarguilePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fumou narguilé?'**
  String get diaryCatalogCNarguilePrompt;

  /// No description provided for @diaryCatalogCCanabLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cannabis'**
  String get diaryCatalogCCanabLabel;

  /// No description provided for @diaryCatalogCCanabPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou cannabis?'**
  String get diaryCatalogCCanabPrompt;

  /// No description provided for @diaryCatalogCAcordoucedoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou cedo'**
  String get diaryCatalogCAcordoucedoLabel;

  /// No description provided for @diaryCatalogCAcordoucedoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou antes das 6h?'**
  String get diaryCatalogCAcordoucedoPrompt;

  /// No description provided for @diaryCatalogCDormiuforaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu fora de casa'**
  String get diaryCatalogCDormiuforaLabel;

  /// No description provided for @diaryCatalogCDormiuforaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu fora de casa?'**
  String get diaryCatalogCDormiuforaPrompt;

  /// No description provided for @diaryCatalogCViagemtrabLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Viagem a trabalho'**
  String get diaryCatalogCViagemtrabLabel;

  /// No description provided for @diaryCatalogCViagemtrabPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Viajou a trabalho?'**
  String get diaryCatalogCViagemtrabPrompt;

  /// No description provided for @diaryCatalogCPrazoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Prazo ou prova'**
  String get diaryCatalogCPrazoLabel;

  /// No description provided for @diaryCatalogCPrazoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve prazo, prova ou entrega importante?'**
  String get diaryCatalogCPrazoPrompt;

  /// No description provided for @diaryCatalogCPublicoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falou em público'**
  String get diaryCatalogCPublicoLabel;

  /// No description provided for @diaryCatalogCPublicoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez apresentação em público?'**
  String get diaryCatalogCPublicoPrompt;

  /// No description provided for @diaryCatalogCCuidadorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuidou de alguém'**
  String get diaryCatalogCCuidadorLabel;

  /// No description provided for @diaryCatalogCCuidadorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuidou de um familiar doente ou idoso?'**
  String get diaryCatalogCCuidadorPrompt;

  /// No description provided for @diaryCatalogCMudancaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mudança'**
  String get diaryCatalogCMudancaLabel;

  /// No description provided for @diaryCatalogCMudancaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está de mudança ou em obra?'**
  String get diaryCatalogCMudancaPrompt;

  /// No description provided for @diaryCatalogCJardimLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jardinagem'**
  String get diaryCatalogCJardimLabel;

  /// No description provided for @diaryCatalogCJardimPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mexeu com plantas?'**
  String get diaryCatalogCJardimPrompt;

  /// No description provided for @diaryCatalogCChuvaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia de chuva'**
  String get diaryCatalogCChuvaLabel;

  /// No description provided for @diaryCatalogCChuvaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Choveu o dia todo?'**
  String get diaryCatalogCChuvaPrompt;

  /// No description provided for @diaryCatalogCSecoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo seco'**
  String get diaryCatalogCSecoLabel;

  /// No description provided for @diaryCatalogCSecoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O ar estava muito seco?'**
  String get diaryCatalogCSecoPrompt;

  /// No description provided for @diaryCatalogCFumacaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Poluição ou fumaça'**
  String get diaryCatalogCFumacaLabel;

  /// No description provided for @diaryCatalogCFumacaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou exposto a poluição ou fumaça?'**
  String get diaryCatalogCFumacaPrompt;

  /// No description provided for @diaryCatalogCFolgaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia de folga'**
  String get diaryCatalogCFolgaLabel;

  /// No description provided for @diaryCatalogCFolgaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi um dia de folga?'**
  String get diaryCatalogCFolgaPrompt;

  /// No description provided for @diaryCatalogCAcordouLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como acordou'**
  String get diaryCatalogCAcordouLabel;

  /// No description provided for @diaryCatalogCAcordouPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como você acordou?'**
  String get diaryCatalogCAcordouPrompt;

  /// No description provided for @diaryCatalogCAlongLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alongamento'**
  String get diaryCatalogCAlongLabel;

  /// No description provided for @diaryCatalogCAlongPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alongou?'**
  String get diaryCatalogCAlongPrompt;

  /// No description provided for @diaryCatalogCMobilLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mobilidade'**
  String get diaryCatalogCMobilLabel;

  /// No description provided for @diaryCatalogCMobilPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez mobilidade?'**
  String get diaryCatalogCMobilPrompt;

  /// No description provided for @diaryCatalogCSaunaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sauna'**
  String get diaryCatalogCSaunaLabel;

  /// No description provided for @diaryCatalogCSaunaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez sauna?'**
  String get diaryCatalogCSaunaPrompt;

  /// No description provided for @diaryCatalogCBanhoqLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Banho quente'**
  String get diaryCatalogCBanhoqLabel;

  /// No description provided for @diaryCatalogCBanhoqPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou banho quente antes de dormir?'**
  String get diaryCatalogCBanhoqPrompt;

  /// No description provided for @diaryCatalogCMassaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Massagem'**
  String get diaryCatalogCMassaLabel;

  /// No description provided for @diaryCatalogCMassaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez massagem?'**
  String get diaryCatalogCMassaPrompt;

  /// No description provided for @diaryCatalogCRoloLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rolo'**
  String get diaryCatalogCRoloLabel;

  /// No description provided for @diaryCatalogCRoloPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou rolo de liberação?'**
  String get diaryCatalogCRoloPrompt;

  /// No description provided for @diaryCatalogCCompressLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Compressão'**
  String get diaryCatalogCCompressLabel;

  /// No description provided for @diaryCatalogCCompressPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou botas de compressão?'**
  String get diaryCatalogCCompressPrompt;

  /// No description provided for @diaryCatalogCFisioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fisioterapia'**
  String get diaryCatalogCFisioLabel;

  /// No description provided for @diaryCatalogCFisioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve fisioterapia?'**
  String get diaryCatalogCFisioPrompt;

  /// No description provided for @diaryCatalogCQuiroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quiropraxia'**
  String get diaryCatalogCQuiroLabel;

  /// No description provided for @diaryCatalogCQuiroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve quiropraxia ou osteopatia?'**
  String get diaryCatalogCQuiroPrompt;

  /// No description provided for @diaryCatalogCAcupLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acupuntura'**
  String get diaryCatalogCAcupLabel;

  /// No description provided for @diaryCatalogCAcupPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez acupuntura?'**
  String get diaryCatalogCAcupPrompt;

  /// No description provided for @diaryCatalogCCochiloLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cochilo'**
  String get diaryCatalogCCochiloLabel;

  /// No description provided for @diaryCatalogCCochiloPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cochilou?'**
  String get diaryCatalogCCochiloPrompt;

  /// No description provided for @diaryCatalogCDescansoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia de descanso'**
  String get diaryCatalogCDescansoLabel;

  /// No description provided for @diaryCatalogCDescansoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi um dia de descanso?'**
  String get diaryCatalogCDescansoPrompt;

  /// No description provided for @diaryCatalogCYogaleveLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Yoga leve'**
  String get diaryCatalogCYogaleveLabel;

  /// No description provided for @diaryCatalogCYogalevePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez yoga restaurativa?'**
  String get diaryCatalogCYogalevePrompt;

  /// No description provided for @diaryCatalogCPescocoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Postura'**
  String get diaryCatalogCPescocoLabel;

  /// No description provided for @diaryCatalogCPescocoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuidou da postura no trabalho?'**
  String get diaryCatalogCPescocoPrompt;

  /// No description provided for @diaryCatalogCBanheiraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Banheira de gelo'**
  String get diaryCatalogCBanheiraLabel;

  /// No description provided for @diaryCatalogCBanheiraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrou na banheira de gelo?'**
  String get diaryCatalogCBanheiraPrompt;

  /// No description provided for @diaryCatalogCCrioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Crioterapia'**
  String get diaryCatalogCCrioLabel;

  /// No description provided for @diaryCatalogCCrioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez crioterapia de corpo inteiro?'**
  String get diaryCatalogCCrioPrompt;

  /// No description provided for @diaryCatalogCContrasteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Banho de contraste'**
  String get diaryCatalogCContrasteLabel;

  /// No description provided for @diaryCatalogCContrastePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alternou água quente e fria?'**
  String get diaryCatalogCContrastePrompt;

  /// No description provided for @diaryCatalogCOfuroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Banho de imersão'**
  String get diaryCatalogCOfuroLabel;

  /// No description provided for @diaryCatalogCOfuroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou banho de imersão ou ofurô?'**
  String get diaryCatalogCOfuroPrompt;

  /// No description provided for @diaryCatalogCPistolaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pistola de massagem'**
  String get diaryCatalogCPistolaLabel;

  /// No description provided for @diaryCatalogCPistolaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou pistola de massagem?'**
  String get diaryCatalogCPistolaPrompt;

  /// No description provided for @diaryCatalogCDrenagemLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Drenagem linfática'**
  String get diaryCatalogCDrenagemLabel;

  /// No description provided for @diaryCatalogCDrenagemPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez drenagem linfática?'**
  String get diaryCatalogCDrenagemPrompt;

  /// No description provided for @diaryCatalogCLuzvermLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Luz vermelha'**
  String get diaryCatalogCLuzvermLabel;

  /// No description provided for @diaryCatalogCLuzvermPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez terapia de luz vermelha?'**
  String get diaryCatalogCLuzvermPrompt;

  /// No description provided for @diaryCatalogCHiperbLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Câmara hiperbárica'**
  String get diaryCatalogCHiperbLabel;

  /// No description provided for @diaryCatalogCHiperbPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez sessão na câmara hiperbárica?'**
  String get diaryCatalogCHiperbPrompt;

  /// No description provided for @diaryCatalogCAlongnoiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alongou antes de dormir'**
  String get diaryCatalogCAlongnoiteLabel;

  /// No description provided for @diaryCatalogCAlongnoitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alongou antes de dormir?'**
  String get diaryCatalogCAlongnoitePrompt;

  /// No description provided for @diaryCatalogCPernasLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pernas para cima'**
  String get diaryCatalogCPernasLabel;

  /// No description provided for @diaryCatalogCPernasPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou com as pernas para cima?'**
  String get diaryCatalogCPernasPrompt;

  /// No description provided for @diaryCatalogCBolinhaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bolinha de liberação'**
  String get diaryCatalogCBolinhaLabel;

  /// No description provided for @diaryCatalogCBolinhaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou bolinha para soltar o músculo?'**
  String get diaryCatalogCBolinhaPrompt;

  /// No description provided for @diaryCatalogCSolLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sol da manhã'**
  String get diaryCatalogCSolLabel;

  /// No description provided for @diaryCatalogCSolPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou sol pela manhã?'**
  String get diaryCatalogCSolPrompt;

  /// No description provided for @diaryCatalogCLuzLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Luz forte à noite'**
  String get diaryCatalogCLuzLabel;

  /// No description provided for @diaryCatalogCLuzPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou em luz forte depois das 21h?'**
  String get diaryCatalogCLuzPrompt;

  /// No description provided for @diaryCatalogCTelaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tela na cama'**
  String get diaryCatalogCTelaLabel;

  /// No description provided for @diaryCatalogCTelaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou celular ou TV na cama?'**
  String get diaryCatalogCTelaPrompt;

  /// No description provided for @diaryCatalogCOculosLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Óculos bloqueador'**
  String get diaryCatalogCOculosLabel;

  /// No description provided for @diaryCatalogCOculosPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou óculos contra luz azul?'**
  String get diaryCatalogCOculosPrompt;

  /// No description provided for @diaryCatalogCQuartoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quarto escuro'**
  String get diaryCatalogCQuartoLabel;

  /// No description provided for @diaryCatalogCQuartoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu em quarto escuro?'**
  String get diaryCatalogCQuartoPrompt;

  /// No description provided for @diaryCatalogCFrescoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quarto fresco'**
  String get diaryCatalogCFrescoLabel;

  /// No description provided for @diaryCatalogCFrescoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu em quarto fresco?'**
  String get diaryCatalogCFrescoPrompt;

  /// No description provided for @diaryCatalogCArcondLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ar-condicionado'**
  String get diaryCatalogCArcondLabel;

  /// No description provided for @diaryCatalogCArcondPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu com ar-condicionado?'**
  String get diaryCatalogCArcondPrompt;

  /// No description provided for @diaryCatalogCVentilLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ventilador'**
  String get diaryCatalogCVentilLabel;

  /// No description provided for @diaryCatalogCVentilPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu com ventilador?'**
  String get diaryCatalogCVentilPrompt;

  /// No description provided for @diaryCatalogCTampaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tampão ou máscara'**
  String get diaryCatalogCTampaoLabel;

  /// No description provided for @diaryCatalogCTampaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou tampão de ouvido ou máscara?'**
  String get diaryCatalogCTampaoPrompt;

  /// No description provided for @diaryCatalogCLerCamaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leu antes de dormir'**
  String get diaryCatalogCLerCamaLabel;

  /// No description provided for @diaryCatalogCLerCamaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leu antes de dormir?'**
  String get diaryCatalogCLerCamaPrompt;

  /// No description provided for @diaryCatalogCDividiuLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dividiu a cama'**
  String get diaryCatalogCDividiuLabel;

  /// No description provided for @diaryCatalogCDividiuPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dividiu a cama com alguém?'**
  String get diaryCatalogCDividiuPrompt;

  /// No description provided for @diaryCatalogCRoncoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ronco do parceiro'**
  String get diaryCatalogCRoncoLabel;

  /// No description provided for @diaryCatalogCRoncoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O ronco de alguém atrapalhou?'**
  String get diaryCatalogCRoncoPrompt;

  /// No description provided for @diaryCatalogCPetcamaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pet na cama'**
  String get diaryCatalogCPetcamaLabel;

  /// No description provided for @diaryCatalogCPetcamaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu com o pet?'**
  String get diaryCatalogCPetcamaPrompt;

  /// No description provided for @diaryCatalogCFilhoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criança acordou'**
  String get diaryCatalogCFilhoLabel;

  /// No description provided for @diaryCatalogCFilhoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi acordado por criança?'**
  String get diaryCatalogCFilhoPrompt;

  /// No description provided for @diaryCatalogCBarulhoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Barulho'**
  String get diaryCatalogCBarulhoLabel;

  /// No description provided for @diaryCatalogCBarulhoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve barulho à noite?'**
  String get diaryCatalogCBarulhoPrompt;

  /// No description provided for @diaryCatalogCCalornoiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calor à noite'**
  String get diaryCatalogCCalornoiteLabel;

  /// No description provided for @diaryCatalogCCalornoitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou calor dormindo?'**
  String get diaryCatalogCCalornoitePrompt;

  /// No description provided for @diaryCatalogCHorarioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mesmo horário'**
  String get diaryCatalogCHorarioLabel;

  /// No description provided for @diaryCatalogCHorarioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deitou no horário de sempre?'**
  String get diaryCatalogCHorarioPrompt;

  /// No description provided for @diaryCatalogCTardouLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deitou tarde'**
  String get diaryCatalogCTardouLabel;

  /// No description provided for @diaryCatalogCTardouPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deitou depois da meia-noite?'**
  String get diaryCatalogCTardouPrompt;

  /// No description provided for @diaryCatalogCDespertLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Despertador'**
  String get diaryCatalogCDespertLabel;

  /// No description provided for @diaryCatalogCDespertPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou com despertador?'**
  String get diaryCatalogCDespertPrompt;

  /// No description provided for @diaryCatalogCSonecaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Soneca'**
  String get diaryCatalogCSonecaLabel;

  /// No description provided for @diaryCatalogCSonecaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apertou soneca no despertador?'**
  String get diaryCatalogCSonecaPrompt;

  /// No description provided for @diaryCatalogCMadrugadaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou de madrugada'**
  String get diaryCatalogCMadrugadaLabel;

  /// No description provided for @diaryCatalogCMadrugadaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou de madrugada e demorou a dormir?'**
  String get diaryCatalogCMadrugadaPrompt;

  /// No description provided for @diaryCatalogCPesadeloLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sonhos agitados'**
  String get diaryCatalogCPesadeloLabel;

  /// No description provided for @diaryCatalogCPesadeloPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve pesadelos ou sonhos agitados?'**
  String get diaryCatalogCPesadeloPrompt;

  /// No description provided for @diaryCatalogCBanhonoiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Banho antes de dormir'**
  String get diaryCatalogCBanhonoiteLabel;

  /// No description provided for @diaryCatalogCBanhonoitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou banho antes de dormir?'**
  String get diaryCatalogCBanhonoitePrompt;

  /// No description provided for @diaryCatalogCRotinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rotina de sono'**
  String get diaryCatalogCRotinaLabel;

  /// No description provided for @diaryCatalogCRotinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez a sua rotina antes de dormir?'**
  String get diaryCatalogCRotinaPrompt;

  /// No description provided for @diaryCatalogCRuidoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ruído branco'**
  String get diaryCatalogCRuidoLabel;

  /// No description provided for @diaryCatalogCRuidoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu com ruído branco?'**
  String get diaryCatalogCRuidoPrompt;

  /// No description provided for @diaryCatalogCMusicadormLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Música para dormir'**
  String get diaryCatalogCMusicadormLabel;

  /// No description provided for @diaryCatalogCMusicadormPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ouviu música para dormir?'**
  String get diaryCatalogCMusicadormPrompt;

  /// No description provided for @diaryCatalogCCobertorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cobertor pesado'**
  String get diaryCatalogCCobertorLabel;

  /// No description provided for @diaryCatalogCCobertorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou cobertor pesado?'**
  String get diaryCatalogCCobertorPrompt;

  /// No description provided for @diaryCatalogCFitabocaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fita na boca'**
  String get diaryCatalogCFitabocaLabel;

  /// No description provided for @diaryCatalogCFitabocaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou fita na boca para dormir?'**
  String get diaryCatalogCFitabocaPrompt;

  /// No description provided for @diaryCatalogCSofaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dormiu no sofá'**
  String get diaryCatalogCSofaLabel;

  /// No description provided for @diaryCatalogCSofaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou no sono no sofá?'**
  String get diaryCatalogCSofaPrompt;

  /// No description provided for @diaryCatalogCCelmadrLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Celular de madrugada'**
  String get diaryCatalogCCelmadrLabel;

  /// No description provided for @diaryCatalogCCelmadrPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Olhou o celular de madrugada?'**
  String get diaryCatalogCCelmadrPrompt;

  /// No description provided for @diaryCatalogCBanheiroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levantou para o banheiro'**
  String get diaryCatalogCBanheiroLabel;

  /// No description provided for @diaryCatalogCBanheiroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levantou para ir ao banheiro à noite?'**
  String get diaryCatalogCBanheiroPrompt;

  /// No description provided for @diaryCatalogCCochilotardeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cochilo depois das 16h'**
  String get diaryCatalogCCochilotardeLabel;

  /// No description provided for @diaryCatalogCCochilotardePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cochilou depois das 16h?'**
  String get diaryCatalogCCochilotardePrompt;

  /// No description provided for @diaryCatalogCDorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor de cabeça'**
  String get diaryCatalogCDorLabel;

  /// No description provided for @diaryCatalogCDorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor de cabeça?'**
  String get diaryCatalogCDorPrompt;

  /// No description provided for @diaryCatalogCEnxaquecaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enxaqueca'**
  String get diaryCatalogCEnxaquecaLabel;

  /// No description provided for @diaryCatalogCEnxaquecaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve enxaqueca?'**
  String get diaryCatalogCEnxaquecaPrompt;

  /// No description provided for @diaryCatalogCDoenteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Doente'**
  String get diaryCatalogCDoenteLabel;

  /// No description provided for @diaryCatalogCDoentePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu doente?'**
  String get diaryCatalogCDoentePrompt;

  /// No description provided for @diaryCatalogCGripeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gripe ou resfriado'**
  String get diaryCatalogCGripeLabel;

  /// No description provided for @diaryCatalogCGripePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve sintomas de gripe ou resfriado?'**
  String get diaryCatalogCGripePrompt;

  /// No description provided for @diaryCatalogCFebreLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Febre'**
  String get diaryCatalogCFebreLabel;

  /// No description provided for @diaryCatalogCFebrePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve febre?'**
  String get diaryCatalogCFebrePrompt;

  /// No description provided for @diaryCatalogCGargantaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor de garganta'**
  String get diaryCatalogCGargantaLabel;

  /// No description provided for @diaryCatalogCGargantaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve dor de garganta?'**
  String get diaryCatalogCGargantaPrompt;

  /// No description provided for @diaryCatalogCTosseLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tosse'**
  String get diaryCatalogCTosseLabel;

  /// No description provided for @diaryCatalogCTossePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve tosse?'**
  String get diaryCatalogCTossePrompt;

  /// No description provided for @diaryCatalogCCongestLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nariz entupido'**
  String get diaryCatalogCCongestLabel;

  /// No description provided for @diaryCatalogCCongestPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou com o nariz entupido?'**
  String get diaryCatalogCCongestPrompt;

  /// No description provided for @diaryCatalogCRiniteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rinite ou alergia'**
  String get diaryCatalogCRiniteLabel;

  /// No description provided for @diaryCatalogCRinitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve crise de rinite ou alergia?'**
  String get diaryCatalogCRinitePrompt;

  /// No description provided for @diaryCatalogCInchacoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Inchaço'**
  String get diaryCatalogCInchacoLabel;

  /// No description provided for @diaryCatalogCInchacoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu inchado?'**
  String get diaryCatalogCInchacoPrompt;

  /// No description provided for @diaryCatalogCIntestinoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Intestino em dia'**
  String get diaryCatalogCIntestinoLabel;

  /// No description provided for @diaryCatalogCIntestinoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O intestino funcionou bem?'**
  String get diaryCatalogCIntestinoPrompt;

  /// No description provided for @diaryCatalogCPresoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Intestino preso'**
  String get diaryCatalogCPresoLabel;

  /// No description provided for @diaryCatalogCPresoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou com o intestino preso?'**
  String get diaryCatalogCPresoPrompt;

  /// No description provided for @diaryCatalogCDiarreiaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Diarreia'**
  String get diaryCatalogCDiarreiaLabel;

  /// No description provided for @diaryCatalogCDiarreiaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve diarreia?'**
  String get diaryCatalogCDiarreiaPrompt;

  /// No description provided for @diaryCatalogCAziaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Azia ou refluxo'**
  String get diaryCatalogCAziaLabel;

  /// No description provided for @diaryCatalogCAziaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve azia ou refluxo?'**
  String get diaryCatalogCAziaPrompt;

  /// No description provided for @diaryCatalogCNauseaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enjoo'**
  String get diaryCatalogCNauseaLabel;

  /// No description provided for @diaryCatalogCNauseaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu enjoo?'**
  String get diaryCatalogCNauseaPrompt;

  /// No description provided for @diaryCatalogCCostasLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor nas costas'**
  String get diaryCatalogCCostasLabel;

  /// No description provided for @diaryCatalogCCostasPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor nas costas?'**
  String get diaryCatalogCCostasPrompt;

  /// No description provided for @diaryCatalogCArticulLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor nas articulações'**
  String get diaryCatalogCArticulLabel;

  /// No description provided for @diaryCatalogCArticulPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor nas articulações?'**
  String get diaryCatalogCArticulPrompt;

  /// No description provided for @diaryCatalogCLesaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lesão'**
  String get diaryCatalogCLesaoLabel;

  /// No description provided for @diaryCatalogCLesaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está com alguma lesão?'**
  String get diaryCatalogCLesaoPrompt;

  /// No description provided for @diaryCatalogCDenteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor de dente'**
  String get diaryCatalogCDenteLabel;

  /// No description provided for @diaryCatalogCDentePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve dor de dente?'**
  String get diaryCatalogCDentePrompt;

  /// No description provided for @diaryCatalogCNevoaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mente nublada'**
  String get diaryCatalogCNevoaLabel;

  /// No description provided for @diaryCatalogCNevoaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu a mente nublada?'**
  String get diaryCatalogCNevoaPrompt;

  /// No description provided for @diaryCatalogCTonturaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tontura'**
  String get diaryCatalogCTonturaLabel;

  /// No description provided for @diaryCatalogCTonturaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu tontura?'**
  String get diaryCatalogCTonturaPrompt;

  /// No description provided for @diaryCatalogCCansacoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cansaço extremo'**
  String get diaryCatalogCCansacoLabel;

  /// No description provided for @diaryCatalogCCansacoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu um cansaço fora do normal?'**
  String get diaryCatalogCCansacoPrompt;

  /// No description provided for @diaryCatalogCAcneLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pele'**
  String get diaryCatalogCAcneLabel;

  /// No description provided for @diaryCatalogCAcnePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve espinhas ou pele irritada?'**
  String get diaryCatalogCAcnePrompt;

  /// No description provided for @diaryCatalogCPalpitLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Palpitação'**
  String get diaryCatalogCPalpitLabel;

  /// No description provided for @diaryCatalogCPalpitPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu o coração acelerar parado?'**
  String get diaryCatalogCPalpitPrompt;

  /// No description provided for @diaryCatalogCVacinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vacina'**
  String get diaryCatalogCVacinaLabel;

  /// No description provided for @diaryCatalogCVacinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vacina?'**
  String get diaryCatalogCVacinaPrompt;

  /// No description provided for @diaryCatalogCConsultaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Consulta médica'**
  String get diaryCatalogCConsultaLabel;

  /// No description provided for @diaryCatalogCConsultaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi ao médico?'**
  String get diaryCatalogCConsultaPrompt;

  /// No description provided for @diaryCatalogCExameLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exame de sangue'**
  String get diaryCatalogCExameLabel;

  /// No description provided for @diaryCatalogCExamePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez exame de sangue?'**
  String get diaryCatalogCExamePrompt;

  /// No description provided for @diaryCatalogCPressaoaltaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pressão alta'**
  String get diaryCatalogCPressaoaltaLabel;

  /// No description provided for @diaryCatalogCPressaoaltaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu a pressão alta?'**
  String get diaryCatalogCPressaoaltaPrompt;

  /// No description provided for @diaryCatalogCPressaobaixaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pressão baixa'**
  String get diaryCatalogCPressaobaixaLabel;

  /// No description provided for @diaryCatalogCPressaobaixaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu a pressão baixa?'**
  String get diaryCatalogCPressaobaixaPrompt;

  /// No description provided for @diaryCatalogCHipoglicLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hipoglicemia'**
  String get diaryCatalogCHipoglicLabel;

  /// No description provided for @diaryCatalogCHipoglicPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve queda de açúcar no sangue?'**
  String get diaryCatalogCHipoglicPrompt;

  /// No description provided for @diaryCatalogCCaibraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cãibra'**
  String get diaryCatalogCCaibraLabel;

  /// No description provided for @diaryCatalogCCaibraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve cãibra?'**
  String get diaryCatalogCCaibraPrompt;

  /// No description provided for @diaryCatalogCOlhosLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Olhos cansados'**
  String get diaryCatalogCOlhosLabel;

  /// No description provided for @diaryCatalogCOlhosPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou com os olhos cansados?'**
  String get diaryCatalogCOlhosPrompt;

  /// No description provided for @diaryCatalogCOuvidoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor de ouvido'**
  String get diaryCatalogCOuvidoLabel;

  /// No description provided for @diaryCatalogCOuvidoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve dor de ouvido?'**
  String get diaryCatalogCOuvidoPrompt;

  /// No description provided for @diaryCatalogCSinusiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinusite'**
  String get diaryCatalogCSinusiteLabel;

  /// No description provided for @diaryCatalogCSinusitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve crise de sinusite?'**
  String get diaryCatalogCSinusitePrompt;

  /// No description provided for @diaryCatalogCAsmaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Crise de asma'**
  String get diaryCatalogCAsmaLabel;

  /// No description provided for @diaryCatalogCAsmaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve crise de asma?'**
  String get diaryCatalogCAsmaPrompt;

  /// No description provided for @diaryCatalogCJoelhoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor no joelho'**
  String get diaryCatalogCJoelhoLabel;

  /// No description provided for @diaryCatalogCJoelhoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor no joelho?'**
  String get diaryCatalogCJoelhoPrompt;

  /// No description provided for @diaryCatalogCOmbroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dor no ombro'**
  String get diaryCatalogCOmbroLabel;

  /// No description provided for @diaryCatalogCOmbroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor no ombro?'**
  String get diaryCatalogCOmbroPrompt;

  /// No description provided for @diaryCatalogCDentistaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dentista'**
  String get diaryCatalogCDentistaLabel;

  /// No description provided for @diaryCatalogCDentistaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi ao dentista?'**
  String get diaryCatalogCDentistaPrompt;

  /// No description provided for @diaryCatalogCProcedimentoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Procedimento ou cirurgia'**
  String get diaryCatalogCProcedimentoLabel;

  /// No description provided for @diaryCatalogCProcedimentoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez algum procedimento médico?'**
  String get diaryCatalogCProcedimentoPrompt;

  /// No description provided for @diaryCatalogCGasesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gases'**
  String get diaryCatalogCGasesLabel;

  /// No description provided for @diaryCatalogCGasesPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve gases ou estufamento?'**
  String get diaryCatalogCGasesPrompt;

  /// No description provided for @diaryCatalogCMenstrLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menstruação'**
  String get diaryCatalogCMenstrLabel;

  /// No description provided for @diaryCatalogCMenstrPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está menstruada?'**
  String get diaryCatalogCMenstrPrompt;

  /// No description provided for @diaryCatalogCFluxoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fluxo intenso'**
  String get diaryCatalogCFluxoLabel;

  /// No description provided for @diaryCatalogCFluxoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'O fluxo está intenso?'**
  String get diaryCatalogCFluxoPrompt;

  /// No description provided for @diaryCatalogCColicaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cólica'**
  String get diaryCatalogCColicaLabel;

  /// No description provided for @diaryCatalogCColicaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve cólica?'**
  String get diaryCatalogCColicaPrompt;

  /// No description provided for @diaryCatalogCTpmLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'TPM'**
  String get diaryCatalogCTpmLabel;

  /// No description provided for @diaryCatalogCTpmPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu sintomas de TPM?'**
  String get diaryCatalogCTpmPrompt;

  /// No description provided for @diaryCatalogCOvulLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovulação'**
  String get diaryCatalogCOvulLabel;

  /// No description provided for @diaryCatalogCOvulPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está ovulando?'**
  String get diaryCatalogCOvulPrompt;

  /// No description provided for @diaryCatalogCAnticonLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Anticoncepcional'**
  String get diaryCatalogCAnticonLabel;

  /// No description provided for @diaryCatalogCAnticonPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou anticoncepcional?'**
  String get diaryCatalogCAnticonPrompt;

  /// No description provided for @diaryCatalogCCaloraoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ondas de calor'**
  String get diaryCatalogCCaloraoLabel;

  /// No description provided for @diaryCatalogCCaloraoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve ondas de calor?'**
  String get diaryCatalogCCaloraoPrompt;

  /// No description provided for @diaryCatalogCSuornoiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suor noturno'**
  String get diaryCatalogCSuornoiteLabel;

  /// No description provided for @diaryCatalogCSuornoitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suou à noite?'**
  String get diaryCatalogCSuornoitePrompt;

  /// No description provided for @diaryCatalogCLibidoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Libido'**
  String get diaryCatalogCLibidoLabel;

  /// No description provided for @diaryCatalogCLibidoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu a libido alta?'**
  String get diaryCatalogCLibidoPrompt;

  /// No description provided for @diaryCatalogCSeiosLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seios sensíveis'**
  String get diaryCatalogCSeiosLabel;

  /// No description provided for @diaryCatalogCSeiosPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu os seios sensíveis?'**
  String get diaryCatalogCSeiosPrompt;

  /// No description provided for @diaryCatalogCRetencaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Retenção de líquido'**
  String get diaryCatalogCRetencaoLabel;

  /// No description provided for @diaryCatalogCRetencaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu retenção de líquido?'**
  String get diaryCatalogCRetencaoPrompt;

  /// No description provided for @diaryCatalogCGravidezLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gravidez'**
  String get diaryCatalogCGravidezLabel;

  /// No description provided for @diaryCatalogCGravidezPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está grávida?'**
  String get diaryCatalogCGravidezPrompt;

  /// No description provided for @diaryCatalogCAmamentLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Amamentação'**
  String get diaryCatalogCAmamentLabel;

  /// No description provided for @diaryCatalogCAmamentPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está amamentando?'**
  String get diaryCatalogCAmamentPrompt;

  /// No description provided for @diaryCatalogCReposicaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reposição hormonal'**
  String get diaryCatalogCReposicaoLabel;

  /// No description provided for @diaryCatalogCReposicaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez reposição hormonal?'**
  String get diaryCatalogCReposicaoPrompt;

  /// No description provided for @diaryCatalogCTestoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Testosterona'**
  String get diaryCatalogCTestoLabel;

  /// No description provided for @diaryCatalogCTestoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aplicou testosterona?'**
  String get diaryCatalogCTestoPrompt;

  /// No description provided for @diaryCatalogCEscapeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escape'**
  String get diaryCatalogCEscapeLabel;

  /// No description provided for @diaryCatalogCEscapePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve escape fora da menstruação?'**
  String get diaryCatalogCEscapePrompt;

  /// No description provided for @diaryCatalogCAcnehormLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acne hormonal'**
  String get diaryCatalogCAcnehormLabel;

  /// No description provided for @diaryCatalogCAcnehormPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve espinhas do ciclo?'**
  String get diaryCatalogCAcnehormPrompt;

  /// No description provided for @diaryCatalogCHumorcicloLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Humor do ciclo'**
  String get diaryCatalogCHumorcicloLabel;

  /// No description provided for @diaryCatalogCHumorcicloPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu o humor mudar com o ciclo?'**
  String get diaryCatalogCHumorcicloPrompt;

  /// No description provided for @diaryCatalogCMenopausaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Menopausa'**
  String get diaryCatalogCMenopausaLabel;

  /// No description provided for @diaryCatalogCMenopausaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu sintomas da menopausa?'**
  String get diaryCatalogCMenopausaPrompt;

  /// No description provided for @diaryCatalogCTesteovulLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teste de ovulação'**
  String get diaryCatalogCTesteovulLabel;

  /// No description provided for @diaryCatalogCTesteovulPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez teste de ovulação?'**
  String get diaryCatalogCTesteovulPrompt;

  /// No description provided for @diaryCatalogCTentandoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentando engravidar'**
  String get diaryCatalogCTentandoLabel;

  /// No description provided for @diaryCatalogCTentandoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está tentando engravidar?'**
  String get diaryCatalogCTentandoPrompt;

  /// No description provided for @diaryCatalogCPospartoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pós-parto'**
  String get diaryCatalogCPospartoLabel;

  /// No description provided for @diaryCatalogCPospartoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está no pós-parto?'**
  String get diaryCatalogCPospartoPrompt;

  /// No description provided for @diaryCatalogCMagLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Magnésio'**
  String get diaryCatalogCMagLabel;

  /// No description provided for @diaryCatalogCMagPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou magnésio?'**
  String get diaryCatalogCMagPrompt;

  /// No description provided for @diaryCatalogCWheyLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Whey'**
  String get diaryCatalogCWheyLabel;

  /// No description provided for @diaryCatalogCWheyPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou whey?'**
  String get diaryCatalogCWheyPrompt;

  /// No description provided for @diaryCatalogCVitdLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina D'**
  String get diaryCatalogCVitdLabel;

  /// No description provided for @diaryCatalogCVitdPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vitamina D?'**
  String get diaryCatalogCVitdPrompt;

  /// No description provided for @diaryCatalogCOmegaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ômega 3'**
  String get diaryCatalogCOmegaLabel;

  /// No description provided for @diaryCatalogCOmegaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou ômega 3?'**
  String get diaryCatalogCOmegaPrompt;

  /// No description provided for @diaryCatalogCColagLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Colágeno'**
  String get diaryCatalogCColagLabel;

  /// No description provided for @diaryCatalogCColagPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou colágeno?'**
  String get diaryCatalogCColagPrompt;

  /// No description provided for @diaryCatalogCAshwaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ashwagandha'**
  String get diaryCatalogCAshwaLabel;

  /// No description provided for @diaryCatalogCAshwaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou ashwagandha?'**
  String get diaryCatalogCAshwaPrompt;

  /// No description provided for @diaryCatalogCZincoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Zinco'**
  String get diaryCatalogCZincoLabel;

  /// No description provided for @diaryCatalogCZincoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou zinco?'**
  String get diaryCatalogCZincoPrompt;

  /// No description provided for @diaryCatalogCFerroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ferro'**
  String get diaryCatalogCFerroLabel;

  /// No description provided for @diaryCatalogCFerroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou ferro?'**
  String get diaryCatalogCFerroPrompt;

  /// No description provided for @diaryCatalogCB12Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina B12'**
  String get diaryCatalogCB12Label;

  /// No description provided for @diaryCatalogCB12Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vitamina B12?'**
  String get diaryCatalogCB12Prompt;

  /// No description provided for @diaryCatalogCComplexobLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Complexo B'**
  String get diaryCatalogCComplexobLabel;

  /// No description provided for @diaryCatalogCComplexobPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou complexo B?'**
  String get diaryCatalogCComplexobPrompt;

  /// No description provided for @diaryCatalogCVitcLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina C'**
  String get diaryCatalogCVitcLabel;

  /// No description provided for @diaryCatalogCVitcPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vitamina C?'**
  String get diaryCatalogCVitcPrompt;

  /// No description provided for @diaryCatalogCK2Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina K2'**
  String get diaryCatalogCK2Label;

  /// No description provided for @diaryCatalogCK2Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vitamina K2?'**
  String get diaryCatalogCK2Prompt;

  /// No description provided for @diaryCatalogCMultiLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Multivitamínico'**
  String get diaryCatalogCMultiLabel;

  /// No description provided for @diaryCatalogCMultiPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou multivitamínico?'**
  String get diaryCatalogCMultiPrompt;

  /// No description provided for @diaryCatalogCProbioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Probiótico'**
  String get diaryCatalogCProbioLabel;

  /// No description provided for @diaryCatalogCProbioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou probiótico?'**
  String get diaryCatalogCProbioPrompt;

  /// No description provided for @diaryCatalogCPsylliumLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fibras (psyllium)'**
  String get diaryCatalogCPsylliumLabel;

  /// No description provided for @diaryCatalogCPsylliumPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou fibra em pó?'**
  String get diaryCatalogCPsylliumPrompt;

  /// No description provided for @diaryCatalogCGlicinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Glicina'**
  String get diaryCatalogCGlicinaLabel;

  /// No description provided for @diaryCatalogCGlicinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou glicina?'**
  String get diaryCatalogCGlicinaPrompt;

  /// No description provided for @diaryCatalogCTeaninaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'L-teanina'**
  String get diaryCatalogCTeaninaLabel;

  /// No description provided for @diaryCatalogCTeaninaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou L-teanina?'**
  String get diaryCatalogCTeaninaPrompt;

  /// No description provided for @diaryCatalogCCafcapLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cafeína em cápsula'**
  String get diaryCatalogCCafcapLabel;

  /// No description provided for @diaryCatalogCCafcapPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cafeína em cápsula?'**
  String get diaryCatalogCCafcapPrompt;

  /// No description provided for @diaryCatalogCPretreinoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pré-treino'**
  String get diaryCatalogCPretreinoLabel;

  /// No description provided for @diaryCatalogCPretreinoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou pré-treino?'**
  String get diaryCatalogCPretreinoPrompt;

  /// No description provided for @diaryCatalogCBetaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Beta-alanina'**
  String get diaryCatalogCBetaLabel;

  /// No description provided for @diaryCatalogCBetaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou beta-alanina?'**
  String get diaryCatalogCBetaPrompt;

  /// No description provided for @diaryCatalogCEletroLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Eletrólitos'**
  String get diaryCatalogCEletroLabel;

  /// No description provided for @diaryCatalogCEletroPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou eletrólitos?'**
  String get diaryCatalogCEletroPrompt;

  /// No description provided for @diaryCatalogCCurcumaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cúrcuma'**
  String get diaryCatalogCCurcumaLabel;

  /// No description provided for @diaryCatalogCCurcumaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cúrcuma?'**
  String get diaryCatalogCCurcumaPrompt;

  /// No description provided for @diaryCatalogCPropolisLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Própolis'**
  String get diaryCatalogCPropolisLabel;

  /// No description provided for @diaryCatalogCPropolisPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou própolis?'**
  String get diaryCatalogCPropolisPrompt;

  /// No description provided for @diaryCatalogCMacaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Maca peruana'**
  String get diaryCatalogCMacaLabel;

  /// No description provided for @diaryCatalogCMacaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou maca peruana?'**
  String get diaryCatalogCMacaPrompt;

  /// No description provided for @diaryCatalogCSpirulLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Spirulina'**
  String get diaryCatalogCSpirulLabel;

  /// No description provided for @diaryCatalogCSpirulPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou spirulina?'**
  String get diaryCatalogCSpirulPrompt;

  /// No description provided for @diaryCatalogCCogumLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cogumelos'**
  String get diaryCatalogCCogumLabel;

  /// No description provided for @diaryCatalogCCogumPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cogumelos adaptógenos?'**
  String get diaryCatalogCCogumPrompt;

  /// No description provided for @diaryCatalogCBiotinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Biotina'**
  String get diaryCatalogCBiotinaLabel;

  /// No description provided for @diaryCatalogCBiotinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou biotina?'**
  String get diaryCatalogCBiotinaPrompt;

  /// No description provided for @diaryCatalogCCalcioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cálcio'**
  String get diaryCatalogCCalcioLabel;

  /// No description provided for @diaryCatalogCCalcioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cálcio?'**
  String get diaryCatalogCCalcioPrompt;

  /// No description provided for @diaryCatalogCSelenioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Selênio'**
  String get diaryCatalogCSelenioLabel;

  /// No description provided for @diaryCatalogCSelenioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou selênio?'**
  String get diaryCatalogCSelenioPrompt;

  /// No description provided for @diaryCatalogCCoq10Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Coenzima Q10'**
  String get diaryCatalogCCoq10Label;

  /// No description provided for @diaryCatalogCCoq10Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou coenzima Q10?'**
  String get diaryCatalogCCoq10Prompt;

  /// No description provided for @diaryCatalogCNacLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'NAC'**
  String get diaryCatalogCNacLabel;

  /// No description provided for @diaryCatalogCNacPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou NAC (N-acetilcisteína)?'**
  String get diaryCatalogCNacPrompt;

  /// No description provided for @diaryCatalogCCitrulinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Citrulina'**
  String get diaryCatalogCCitrulinaLabel;

  /// No description provided for @diaryCatalogCCitrulinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou citrulina?'**
  String get diaryCatalogCCitrulinaPrompt;

  /// No description provided for @diaryCatalogCGlutaminaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Glutamina'**
  String get diaryCatalogCGlutaminaLabel;

  /// No description provided for @diaryCatalogCGlutaminaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou glutamina?'**
  String get diaryCatalogCGlutaminaPrompt;

  /// No description provided for @diaryCatalogCBcaaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'BCAA'**
  String get diaryCatalogCBcaaLabel;

  /// No description provided for @diaryCatalogCBcaaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou BCAA?'**
  String get diaryCatalogCBcaaPrompt;

  /// No description provided for @diaryCatalogCTaurinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Taurina'**
  String get diaryCatalogCTaurinaLabel;

  /// No description provided for @diaryCatalogCTaurinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou taurina?'**
  String get diaryCatalogCTaurinaPrompt;

  /// No description provided for @diaryCatalogCCarnitinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carnitina'**
  String get diaryCatalogCCarnitinaLabel;

  /// No description provided for @diaryCatalogCCarnitinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou carnitina?'**
  String get diaryCatalogCCarnitinaPrompt;

  /// No description provided for @diaryCatalogCTriptofanoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Triptofano'**
  String get diaryCatalogCTriptofanoLabel;

  /// No description provided for @diaryCatalogCTriptofanoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou triptofano?'**
  String get diaryCatalogCTriptofanoPrompt;

  /// No description provided for @diaryCatalogCGabaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'GABA'**
  String get diaryCatalogCGabaLabel;

  /// No description provided for @diaryCatalogCGabaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou GABA?'**
  String get diaryCatalogCGabaPrompt;

  /// No description provided for @diaryCatalogCValerianaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Valeriana ou passiflora'**
  String get diaryCatalogCValerianaLabel;

  /// No description provided for @diaryCatalogCValerianaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou valeriana ou passiflora?'**
  String get diaryCatalogCValerianaPrompt;

  /// No description provided for @diaryCatalogCFolicoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ácido fólico'**
  String get diaryCatalogCFolicoLabel;

  /// No description provided for @diaryCatalogCFolicoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou ácido fólico?'**
  String get diaryCatalogCFolicoPrompt;

  /// No description provided for @diaryCatalogCViteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina E'**
  String get diaryCatalogCViteLabel;

  /// No description provided for @diaryCatalogCVitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vitamina E?'**
  String get diaryCatalogCVitePrompt;

  /// No description provided for @diaryCatalogCResverLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Resveratrol'**
  String get diaryCatalogCResverLabel;

  /// No description provided for @diaryCatalogCResverPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou resveratrol?'**
  String get diaryCatalogCResverPrompt;

  /// No description provided for @diaryCatalogCBerberLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Berberina'**
  String get diaryCatalogCBerberLabel;

  /// No description provided for @diaryCatalogCBerberPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou berberina?'**
  String get diaryCatalogCBerberPrompt;

  /// No description provided for @diaryCatalogCInositolLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Inositol'**
  String get diaryCatalogCInositolLabel;

  /// No description provided for @diaryCatalogCInositolPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou inositol?'**
  String get diaryCatalogCInositolPrompt;

  /// No description provided for @diaryCatalogCMelatLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Melatonina'**
  String get diaryCatalogCMelatLabel;

  /// No description provided for @diaryCatalogCMelatPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou melatonina?'**
  String get diaryCatalogCMelatPrompt;

  /// No description provided for @diaryCatalogCRemedLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para dormir'**
  String get diaryCatalogCRemedLabel;

  /// No description provided for @diaryCatalogCRemedPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para dormir?'**
  String get diaryCatalogCRemedPrompt;

  /// No description provided for @diaryCatalogCAnalgLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Analgésico'**
  String get diaryCatalogCAnalgLabel;

  /// No description provided for @diaryCatalogCAnalgPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou analgésico (dipirona, paracetamol)?'**
  String get diaryCatalogCAnalgPrompt;

  /// No description provided for @diaryCatalogCAntiinfLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Anti-inflamatório'**
  String get diaryCatalogCAntiinfLabel;

  /// No description provided for @diaryCatalogCAntiinfPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou anti-inflamatório?'**
  String get diaryCatalogCAntiinfPrompt;

  /// No description provided for @diaryCatalogCAntialLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antialérgico'**
  String get diaryCatalogCAntialLabel;

  /// No description provided for @diaryCatalogCAntialPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou antialérgico?'**
  String get diaryCatalogCAntialPrompt;

  /// No description provided for @diaryCatalogCDescongLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descongestionante'**
  String get diaryCatalogCDescongLabel;

  /// No description provided for @diaryCatalogCDescongPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou descongestionante nasal?'**
  String get diaryCatalogCDescongPrompt;

  /// No description provided for @diaryCatalogCAntibLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antibiótico'**
  String get diaryCatalogCAntibLabel;

  /// No description provided for @diaryCatalogCAntibPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou antibiótico?'**
  String get diaryCatalogCAntibPrompt;

  /// No description provided for @diaryCatalogCCorticLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corticoide'**
  String get diaryCatalogCCorticLabel;

  /// No description provided for @diaryCatalogCCorticPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou corticoide?'**
  String get diaryCatalogCCorticPrompt;

  /// No description provided for @diaryCatalogCRelaxmuscLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Relaxante muscular'**
  String get diaryCatalogCRelaxmuscLabel;

  /// No description provided for @diaryCatalogCRelaxmuscPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou relaxante muscular?'**
  String get diaryCatalogCRelaxmuscPrompt;

  /// No description provided for @diaryCatalogCEnjooLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para enjoo'**
  String get diaryCatalogCEnjooLabel;

  /// No description provided for @diaryCatalogCEnjooPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para enjoo?'**
  String get diaryCatalogCEnjooPrompt;

  /// No description provided for @diaryCatalogCAnsiolLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ansiolítico'**
  String get diaryCatalogCAnsiolLabel;

  /// No description provided for @diaryCatalogCAnsiolPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou ansiolítico?'**
  String get diaryCatalogCAnsiolPrompt;

  /// No description provided for @diaryCatalogCAntidepLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antidepressivo'**
  String get diaryCatalogCAntidepLabel;

  /// No description provided for @diaryCatalogCAntidepPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou antidepressivo?'**
  String get diaryCatalogCAntidepPrompt;

  /// No description provided for @diaryCatalogCEstimLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para TDAH'**
  String get diaryCatalogCEstimLabel;

  /// No description provided for @diaryCatalogCEstimPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para TDAH?'**
  String get diaryCatalogCEstimPrompt;

  /// No description provided for @diaryCatalogCPressaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio de pressão'**
  String get diaryCatalogCPressaoLabel;

  /// No description provided for @diaryCatalogCPressaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio de pressão?'**
  String get diaryCatalogCPressaoPrompt;

  /// No description provided for @diaryCatalogCTireoideLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tireoide'**
  String get diaryCatalogCTireoideLabel;

  /// No description provided for @diaryCatalogCTireoidePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio de tireoide?'**
  String get diaryCatalogCTireoidePrompt;

  /// No description provided for @diaryCatalogCDiabetesLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Diabetes'**
  String get diaryCatalogCDiabetesLabel;

  /// No description provided for @diaryCatalogCDiabetesPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio ou insulina para diabetes?'**
  String get diaryCatalogCDiabetesPrompt;

  /// No description provided for @diaryCatalogCGlp1Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio GLP-1'**
  String get diaryCatalogCGlp1Label;

  /// No description provided for @diaryCatalogCGlp1Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aplicou o remédio injetável para emagrecer ou diabetes (semaglutida, tirzepatida)?'**
  String get diaryCatalogCGlp1Prompt;

  /// No description provided for @diaryCatalogCAnticoncep2Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hormônio'**
  String get diaryCatalogCAnticoncep2Label;

  /// No description provided for @diaryCatalogCAnticoncep2Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou algum hormônio?'**
  String get diaryCatalogCAnticoncep2Prompt;

  /// No description provided for @diaryCatalogCIsotretLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Isotretinoína'**
  String get diaryCatalogCIsotretLabel;

  /// No description provided for @diaryCatalogCIsotretPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou isotretinoína (remédio para acne)?'**
  String get diaryCatalogCIsotretPrompt;

  /// No description provided for @diaryCatalogCMinoxLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Minoxidil'**
  String get diaryCatalogCMinoxLabel;

  /// No description provided for @diaryCatalogCMinoxPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou minoxidil?'**
  String get diaryCatalogCMinoxPrompt;

  /// No description provided for @diaryCatalogCFinastLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Finasterida'**
  String get diaryCatalogCFinastLabel;

  /// No description provided for @diaryCatalogCFinastPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou finasterida?'**
  String get diaryCatalogCFinastPrompt;

  /// No description provided for @diaryCatalogCNotempoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédios no horário'**
  String get diaryCatalogCNotempoLabel;

  /// No description provided for @diaryCatalogCNotempoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou os remédios no horário certo?'**
  String get diaryCatalogCNotempoPrompt;

  /// No description provided for @diaryCatalogCEsqueceuLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esqueceu o remédio'**
  String get diaryCatalogCEsqueceuLabel;

  /// No description provided for @diaryCatalogCEsqueceuPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esqueceu de tomar algum remédio?'**
  String get diaryCatalogCEsqueceuPrompt;

  /// No description provided for @diaryCatalogCProtgastLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Protetor gástrico'**
  String get diaryCatalogCProtgastLabel;

  /// No description provided for @diaryCatalogCProtgastPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou omeprazol ou protetor do estômago?'**
  String get diaryCatalogCProtgastPrompt;

  /// No description provided for @diaryCatalogCAntiacidoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antiácido'**
  String get diaryCatalogCAntiacidoLabel;

  /// No description provided for @diaryCatalogCAntiacidoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou antiácido?'**
  String get diaryCatalogCAntiacidoPrompt;

  /// No description provided for @diaryCatalogCLaxanteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Laxante'**
  String get diaryCatalogCLaxanteLabel;

  /// No description provided for @diaryCatalogCLaxantePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou laxante?'**
  String get diaryCatalogCLaxantePrompt;

  /// No description provided for @diaryCatalogCAntidiarLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antidiarreico'**
  String get diaryCatalogCAntidiarLabel;

  /// No description provided for @diaryCatalogCAntidiarPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para diarreia?'**
  String get diaryCatalogCAntidiarPrompt;

  /// No description provided for @diaryCatalogCColicaremLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para cólica'**
  String get diaryCatalogCColicaremLabel;

  /// No description provided for @diaryCatalogCColicaremPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para cólica?'**
  String get diaryCatalogCColicaremPrompt;

  /// No description provided for @diaryCatalogCEnxaqremLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para enxaqueca'**
  String get diaryCatalogCEnxaqremLabel;

  /// No description provided for @diaryCatalogCEnxaqremPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para enxaqueca?'**
  String get diaryCatalogCEnxaqremPrompt;

  /// No description provided for @diaryCatalogCAntitermicoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antitérmico'**
  String get diaryCatalogCAntitermicoLabel;

  /// No description provided for @diaryCatalogCAntitermicoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para febre?'**
  String get diaryCatalogCAntitermicoPrompt;

  /// No description provided for @diaryCatalogCXaropeLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Xarope'**
  String get diaryCatalogCXaropeLabel;

  /// No description provided for @diaryCatalogCXaropePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou xarope para tosse?'**
  String get diaryCatalogCXaropePrompt;

  /// No description provided for @diaryCatalogCBombinhaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bombinha de asma'**
  String get diaryCatalogCBombinhaLabel;

  /// No description provided for @diaryCatalogCBombinhaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou bombinha?'**
  String get diaryCatalogCBombinhaPrompt;

  /// No description provided for @diaryCatalogCSpraynasalLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Spray nasal com corticoide'**
  String get diaryCatalogCSpraynasalLabel;

  /// No description provided for @diaryCatalogCSpraynasalPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou spray nasal com corticoide?'**
  String get diaryCatalogCSpraynasalPrompt;

  /// No description provided for @diaryCatalogCColirioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Colírio'**
  String get diaryCatalogCColirioLabel;

  /// No description provided for @diaryCatalogCColirioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou colírio?'**
  String get diaryCatalogCColirioPrompt;

  /// No description provided for @diaryCatalogCPomadaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pomada'**
  String get diaryCatalogCPomadaLabel;

  /// No description provided for @diaryCatalogCPomadaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou pomada ou creme de tratamento?'**
  String get diaryCatalogCPomadaPrompt;

  /// No description provided for @diaryCatalogCAntifungLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antifúngico'**
  String get diaryCatalogCAntifungLabel;

  /// No description provided for @diaryCatalogCAntifungPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou antifúngico?'**
  String get diaryCatalogCAntifungPrompt;

  /// No description provided for @diaryCatalogCAntiviralLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Antiviral'**
  String get diaryCatalogCAntiviralLabel;

  /// No description provided for @diaryCatalogCAntiviralPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou antiviral?'**
  String get diaryCatalogCAntiviralPrompt;

  /// No description provided for @diaryCatalogCEstatinaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio de colesterol'**
  String get diaryCatalogCEstatinaLabel;

  /// No description provided for @diaryCatalogCEstatinaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para colesterol?'**
  String get diaryCatalogCEstatinaPrompt;

  /// No description provided for @diaryCatalogCAnticoagLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Anticoagulante'**
  String get diaryCatalogCAnticoagLabel;

  /// No description provided for @diaryCatalogCAnticoagPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou anticoagulante?'**
  String get diaryCatalogCAnticoagPrompt;

  /// No description provided for @diaryCatalogCMetformLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metformina'**
  String get diaryCatalogCMetformLabel;

  /// No description provided for @diaryCatalogCMetformPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou metformina?'**
  String get diaryCatalogCMetformPrompt;

  /// No description provided for @diaryCatalogCAnticonvLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Anticonvulsivante'**
  String get diaryCatalogCAnticonvLabel;

  /// No description provided for @diaryCatalogCAnticonvPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou anticonvulsivante?'**
  String get diaryCatalogCAnticonvPrompt;

  /// No description provided for @diaryCatalogCEstabilLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estabilizador de humor'**
  String get diaryCatalogCEstabilLabel;

  /// No description provided for @diaryCatalogCEstabilPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou estabilizador de humor?'**
  String get diaryCatalogCEstabilPrompt;

  /// No description provided for @diaryCatalogCInjecaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vitamina injetável'**
  String get diaryCatalogCInjecaoLabel;

  /// No description provided for @diaryCatalogCInjecaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou alguma vitamina injetável?'**
  String get diaryCatalogCInjecaoPrompt;

  /// No description provided for @diaryCatalogCProtetorLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Protetor solar'**
  String get diaryCatalogCProtetorLabel;

  /// No description provided for @diaryCatalogCProtetorPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou protetor solar?'**
  String get diaryCatalogCProtetorPrompt;

  /// No description provided for @diaryCatalogCSkincareLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Skincare'**
  String get diaryCatalogCSkincareLabel;

  /// No description provided for @diaryCatalogCSkincarePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez a rotina de cuidados com a pele?'**
  String get diaryCatalogCSkincarePrompt;

  /// No description provided for @diaryCatalogCHidratLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hidratou a pele'**
  String get diaryCatalogCHidratLabel;

  /// No description provided for @diaryCatalogCHidratPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou hidratante?'**
  String get diaryCatalogCHidratPrompt;

  /// No description provided for @diaryCatalogCFiodentalLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fio dental'**
  String get diaryCatalogCFiodentalLabel;

  /// No description provided for @diaryCatalogCFiodentalPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou fio dental?'**
  String get diaryCatalogCFiodentalPrompt;

  /// No description provided for @diaryCatalogCPausaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausas no trabalho'**
  String get diaryCatalogCPausaLabel;

  /// No description provided for @diaryCatalogCPausaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez pausas durante o trabalho?'**
  String get diaryCatalogCPausaPrompt;

  /// No description provided for @diaryCatalogCPostura2Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ergonomia'**
  String get diaryCatalogCPostura2Label;

  /// No description provided for @diaryCatalogCPostura2Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalhou numa posição confortável?'**
  String get diaryCatalogCPostura2Prompt;

  /// No description provided for @diaryCatalogCCelnoiteLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modo noturno'**
  String get diaryCatalogCCelnoiteLabel;

  /// No description provided for @diaryCatalogCCelnoitePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deixou o celular no modo noturno?'**
  String get diaryCatalogCCelnoitePrompt;

  /// No description provided for @diaryCatalogCOrganizouLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Organizou o dia'**
  String get diaryCatalogCOrganizouLabel;

  /// No description provided for @diaryCatalogCOrganizouPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Planejou o dia com antecedência?'**
  String get diaryCatalogCOrganizouPrompt;

  /// No description provided for @diaryCatalogCNatureza2Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Contato com a natureza'**
  String get diaryCatalogCNatureza2Label;

  /// No description provided for @diaryCatalogCNatureza2Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pisou na grama ou tocou a natureza?'**
  String get diaryCatalogCNatureza2Prompt;

  /// No description provided for @diaryCatalogCR130Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levantou a cada hora'**
  String get diaryCatalogCR130Label;

  /// No description provided for @diaryCatalogCR130Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levantou da cadeira a cada hora?'**
  String get diaryCatalogCR130Prompt;

  /// No description provided for @diaryCatalogCR131Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escada em vez do elevador'**
  String get diaryCatalogCR131Label;

  /// No description provided for @diaryCatalogCR131Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou a escada em vez do elevador?'**
  String get diaryCatalogCR131Prompt;

  /// No description provided for @diaryCatalogCR132Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausa ativa no trabalho'**
  String get diaryCatalogCR132Label;

  /// No description provided for @diaryCatalogCR132Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez pausas para se mexer no trabalho?'**
  String get diaryCatalogCR132Prompt;

  /// No description provided for @diaryCatalogCR133Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregou peso no dia a dia'**
  String get diaryCatalogCR133Label;

  /// No description provided for @diaryCatalogCR133Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregou peso (compras, criança no colo)?'**
  String get diaryCatalogCR133Prompt;

  /// No description provided for @diaryCatalogCR134Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Brincou com as crianças'**
  String get diaryCatalogCR134Label;

  /// No description provided for @diaryCatalogCR134Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Brincou ativamente com as crianças?'**
  String get diaryCatalogCR134Prompt;

  /// No description provided for @diaryCatalogCR136Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou o celular ao acordar'**
  String get diaryCatalogCR136Label;

  /// No description provided for @diaryCatalogCR136Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pegou o celular logo ao acordar?'**
  String get diaryCatalogCR136Prompt;

  /// No description provided for @diaryCatalogCR137Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Celular nas refeições'**
  String get diaryCatalogCR137Label;

  /// No description provided for @diaryCatalogCR137Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou o celular durante as refeições?'**
  String get diaryCatalogCR137Prompt;

  /// No description provided for @diaryCatalogCR138Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'WhatsApp do trabalho fora do horário'**
  String get diaryCatalogCR138Label;

  /// No description provided for @diaryCatalogCR138Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Respondeu trabalho fora do horário?'**
  String get diaryCatalogCR138Prompt;

  /// No description provided for @diaryCatalogCR139Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vídeos curtos'**
  String get diaryCatalogCR139Label;

  /// No description provided for @diaryCatalogCR139Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou rolando vídeos curtos (Reels, TikTok)?'**
  String get diaryCatalogCR139Prompt;

  /// No description provided for @diaryCatalogCR1310Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jogos no celular'**
  String get diaryCatalogCR1310Label;

  /// No description provided for @diaryCatalogCR1310Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jogou no celular?'**
  String get diaryCatalogCR1310Prompt;

  /// No description provided for @diaryCatalogCR1311Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apostas online'**
  String get diaryCatalogCR1311Label;

  /// No description provided for @diaryCatalogCR1311Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez apostas online?'**
  String get diaryCatalogCR1311Prompt;

  /// No description provided for @diaryCatalogCR1312Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausa para os olhos'**
  String get diaryCatalogCR1312Label;

  /// No description provided for @diaryCatalogCR1312Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez pausas para descansar os olhos?'**
  String get diaryCatalogCR1312Prompt;

  /// No description provided for @diaryCatalogCR1313Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modo foco'**
  String get diaryCatalogCR1313Label;

  /// No description provided for @diaryCatalogCR1313Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usou o modo foco?'**
  String get diaryCatalogCR1313Prompt;

  /// No description provided for @diaryCatalogCR1314Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Notificações desligadas'**
  String get diaryCatalogCR1314Label;

  /// No description provided for @diaryCatalogCR1314Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desligou as notificações?'**
  String get diaryCatalogCR1314Prompt;

  /// No description provided for @diaryCatalogCR1315Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Trabalho sem interrupção'**
  String get diaryCatalogCR1315Label;

  /// No description provided for @diaryCatalogCR1315Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um bloco de trabalho sem interrupção?'**
  String get diaryCatalogCR1315Prompt;

  /// No description provided for @diaryCatalogCR1316Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Celular fora do quarto'**
  String get diaryCatalogCR1316Label;

  /// No description provided for @diaryCatalogCR1316Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deixou o celular fora do quarto?'**
  String get diaryCatalogCR1316Prompt;

  /// No description provided for @diaryCatalogCR1317Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escovou os dentes 3 vezes'**
  String get diaryCatalogCR1317Label;

  /// No description provided for @diaryCatalogCR1317Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escovou os dentes 3 vezes?'**
  String get diaryCatalogCR1317Prompt;

  /// No description provided for @diaryCatalogCR1318Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tirou a maquiagem'**
  String get diaryCatalogCR1318Label;

  /// No description provided for @diaryCatalogCR1318Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tirou a maquiagem antes de dormir?'**
  String get diaryCatalogCR1318Prompt;

  /// No description provided for @diaryCatalogCR1319Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuidou do cabelo'**
  String get diaryCatalogCR1319Label;

  /// No description provided for @diaryCatalogCR1319Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez hidratação ou cuidado no cabelo?'**
  String get diaryCatalogCR1319Prompt;

  /// No description provided for @diaryCatalogCR1320Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Unhas'**
  String get diaryCatalogCR1320Label;

  /// No description provided for @diaryCatalogCR1320Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez as unhas?'**
  String get diaryCatalogCR1320Prompt;

  /// No description provided for @diaryCatalogCR1321Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Barba'**
  String get diaryCatalogCR1321Label;

  /// No description provided for @diaryCatalogCR1321Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez a barba?'**
  String get diaryCatalogCR1321Prompt;

  /// No description provided for @diaryCatalogCR1322Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Repelente'**
  String get diaryCatalogCR1322Label;

  /// No description provided for @diaryCatalogCR1322Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou repelente?'**
  String get diaryCatalogCR1322Prompt;

  /// No description provided for @diaryCatalogCR1323Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hidratou os lábios'**
  String get diaryCatalogCR1323Label;

  /// No description provided for @diaryCatalogCR1323Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hidratou os lábios?'**
  String get diaryCatalogCR1323Prompt;

  /// No description provided for @diaryCatalogCR1324Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo para si'**
  String get diaryCatalogCR1324Label;

  /// No description provided for @diaryCatalogCR1324Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um tempo só para você?'**
  String get diaryCatalogCR1324Prompt;

  /// No description provided for @diaryCatalogCR1325Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dipirona'**
  String get diaryCatalogCR1325Label;

  /// No description provided for @diaryCatalogCR1325Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou dipirona?'**
  String get diaryCatalogCR1325Prompt;

  /// No description provided for @diaryCatalogCR1326Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Paracetamol'**
  String get diaryCatalogCR1326Label;

  /// No description provided for @diaryCatalogCR1326Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou paracetamol?'**
  String get diaryCatalogCR1326Prompt;

  /// No description provided for @diaryCatalogCR1327Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ibuprofeno'**
  String get diaryCatalogCR1327Label;

  /// No description provided for @diaryCatalogCR1327Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou ibuprofeno?'**
  String get diaryCatalogCR1327Prompt;

  /// No description provided for @diaryCatalogCR1328Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nimesulida'**
  String get diaryCatalogCR1328Label;

  /// No description provided for @diaryCatalogCR1328Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou nimesulida?'**
  String get diaryCatalogCR1328Prompt;

  /// No description provided for @diaryCatalogCR1329Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Relaxante com analgésico'**
  String get diaryCatalogCR1329Label;

  /// No description provided for @diaryCatalogCR1329Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou relaxante muscular com analgésico?'**
  String get diaryCatalogCR1329Prompt;

  /// No description provided for @diaryCatalogCR1330Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Omeprazol'**
  String get diaryCatalogCR1330Label;

  /// No description provided for @diaryCatalogCR1330Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou omeprazol?'**
  String get diaryCatalogCR1330Prompt;

  /// No description provided for @diaryCatalogCR1331Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para gases'**
  String get diaryCatalogCR1331Label;

  /// No description provided for @diaryCatalogCR1331Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para gases?'**
  String get diaryCatalogCR1331Prompt;

  /// No description provided for @diaryCatalogCR1332Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Losartana'**
  String get diaryCatalogCR1332Label;

  /// No description provided for @diaryCatalogCR1332Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou losartana?'**
  String get diaryCatalogCR1332Prompt;

  /// No description provided for @diaryCatalogCR1333Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levotiroxina'**
  String get diaryCatalogCR1333Label;

  /// No description provided for @diaryCatalogCR1333Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou levotiroxina?'**
  String get diaryCatalogCR1333Prompt;

  /// No description provided for @diaryCatalogCR1334Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sertralina ou escitalopram'**
  String get diaryCatalogCR1334Label;

  /// No description provided for @diaryCatalogCR1334Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou o antidepressivo?'**
  String get diaryCatalogCR1334Prompt;

  /// No description provided for @diaryCatalogCR1335Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Clonazepam'**
  String get diaryCatalogCR1335Label;

  /// No description provided for @diaryCatalogCR1335Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou clonazepam?'**
  String get diaryCatalogCR1335Prompt;

  /// No description provided for @diaryCatalogCR1336Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Zolpidem'**
  String get diaryCatalogCR1336Label;

  /// No description provided for @diaryCatalogCR1336Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou zolpidem?'**
  String get diaryCatalogCR1336Prompt;

  /// No description provided for @diaryCatalogCR1337Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Loratadina'**
  String get diaryCatalogCR1337Label;

  /// No description provided for @diaryCatalogCR1337Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou loratadina?'**
  String get diaryCatalogCR1337Prompt;

  /// No description provided for @diaryCatalogCR1338Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Insulina'**
  String get diaryCatalogCR1338Label;

  /// No description provided for @diaryCatalogCR1338Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aplicou insulina?'**
  String get diaryCatalogCR1338Prompt;

  /// No description provided for @diaryCatalogCR1339Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sildenafila ou tadalafila'**
  String get diaryCatalogCR1339Label;

  /// No description provided for @diaryCatalogCR1339Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou sildenafila ou tadalafila?'**
  String get diaryCatalogCR1339Prompt;

  /// No description provided for @diaryCatalogCR1340Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Lavagem nasal com soro'**
  String get diaryCatalogCR1340Label;

  /// No description provided for @diaryCatalogCR1340Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez lavagem nasal com soro?'**
  String get diaryCatalogCR1340Prompt;

  /// No description provided for @diaryCatalogCR1341Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remédio para infecção urinária'**
  String get diaryCatalogCR1341Label;

  /// No description provided for @diaryCatalogCR1341Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou remédio para infecção urinária?'**
  String get diaryCatalogCR1341Prompt;

  /// No description provided for @diaryCatalogCR1342Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Termogênico'**
  String get diaryCatalogCR1342Label;

  /// No description provided for @diaryCatalogCR1342Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou termogênico?'**
  String get diaryCatalogCR1342Prompt;

  /// No description provided for @diaryCatalogCR1343Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hipercalórico'**
  String get diaryCatalogCR1343Label;

  /// No description provided for @diaryCatalogCR1343Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou hipercalórico?'**
  String get diaryCatalogCR1343Prompt;

  /// No description provided for @diaryCatalogCR1344Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Picolinato de cromo'**
  String get diaryCatalogCR1344Label;

  /// No description provided for @diaryCatalogCR1344Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou picolinato de cromo?'**
  String get diaryCatalogCR1344Prompt;

  /// No description provided for @diaryCatalogCR1345Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Óleo de prímula'**
  String get diaryCatalogCR1345Label;

  /// No description provided for @diaryCatalogCR1345Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou óleo de prímula?'**
  String get diaryCatalogCR1345Prompt;

  /// No description provided for @diaryCatalogCR1346Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Levedo de cerveja'**
  String get diaryCatalogCR1346Label;

  /// No description provided for @diaryCatalogCR1346Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou levedo de cerveja?'**
  String get diaryCatalogCR1346Prompt;

  /// No description provided for @diaryCatalogCR1347Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vinagre de maçã em cápsula'**
  String get diaryCatalogCR1347Label;

  /// No description provided for @diaryCatalogCR1347Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou vinagre de maçã em cápsula?'**
  String get diaryCatalogCR1347Prompt;

  /// No description provided for @diaryCatalogCR1348Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cranberry'**
  String get diaryCatalogCR1348Label;

  /// No description provided for @diaryCatalogCR1348Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou cranberry?'**
  String get diaryCatalogCR1348Prompt;

  /// No description provided for @diaryCatalogCR1349Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Polivitamínico infantil'**
  String get diaryCatalogCR1349Label;

  /// No description provided for @diaryCatalogCR1349Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Deu polivitamínico para a criança?'**
  String get diaryCatalogCR1349Prompt;

  /// No description provided for @diaryCatalogCR1350Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'DIU'**
  String get diaryCatalogCR1350Label;

  /// No description provided for @diaryCatalogCR1350Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usa DIU?'**
  String get diaryCatalogCR1350Prompt;

  /// No description provided for @diaryCatalogCR1351Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Implante contraceptivo'**
  String get diaryCatalogCR1351Label;

  /// No description provided for @diaryCatalogCR1351Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Usa implante contraceptivo?'**
  String get diaryCatalogCR1351Prompt;

  /// No description provided for @diaryCatalogCR1352Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Injeção anticoncepcional'**
  String get diaryCatalogCR1352Label;

  /// No description provided for @diaryCatalogCR1352Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou a injeção anticoncepcional?'**
  String get diaryCatalogCR1352Prompt;

  /// No description provided for @diaryCatalogCR1353Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pílula do dia seguinte'**
  String get diaryCatalogCR1353Label;

  /// No description provided for @diaryCatalogCR1353Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou a pílula do dia seguinte?'**
  String get diaryCatalogCR1353Prompt;

  /// No description provided for @diaryCatalogCR1354Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esqueceu a pílula'**
  String get diaryCatalogCR1354Label;

  /// No description provided for @diaryCatalogCR1354Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esqueceu o anticoncepcional?'**
  String get diaryCatalogCR1354Prompt;

  /// No description provided for @diaryCatalogCR1355Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Endometriose'**
  String get diaryCatalogCR1355Label;

  /// No description provided for @diaryCatalogCR1355Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu dor de endometriose?'**
  String get diaryCatalogCR1355Prompt;

  /// No description provided for @diaryCatalogCR1356Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovário policístico (SOP)'**
  String get diaryCatalogCR1356Label;

  /// No description provided for @diaryCatalogCR1356Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sintomas de ovário policístico?'**
  String get diaryCatalogCR1356Prompt;

  /// No description provided for @diaryCatalogCR1357Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Candidíase'**
  String get diaryCatalogCR1357Label;

  /// No description provided for @diaryCatalogCR1357Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve candidíase?'**
  String get diaryCatalogCR1357Prompt;

  /// No description provided for @diaryCatalogCR1358Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Infecção urinária'**
  String get diaryCatalogCR1358Label;

  /// No description provided for @diaryCatalogCR1358Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve infecção urinária?'**
  String get diaryCatalogCR1358Prompt;

  /// No description provided for @diaryCatalogCR1359Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Secura vaginal'**
  String get diaryCatalogCR1359Label;

  /// No description provided for @diaryCatalogCR1359Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu secura vaginal?'**
  String get diaryCatalogCR1359Prompt;

  /// No description provided for @diaryCatalogCR1360Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Queda de cabelo'**
  String get diaryCatalogCR1360Label;

  /// No description provided for @diaryCatalogCR1360Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Notou queda de cabelo?'**
  String get diaryCatalogCR1360Prompt;

  /// No description provided for @diaryCatalogCR1361Label.
  ///
  /// In pt_BR, this message translates to:
  /// **'Disfunção erétil'**
  String get diaryCatalogCR1361Label;

  /// No description provided for @diaryCatalogCR1361Prompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve dificuldade de ereção?'**
  String get diaryCatalogCR1361Prompt;

  /// No description provided for @diaryCatalogCWDesafioLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encarou como desafio'**
  String get diaryCatalogCWDesafioLabel;

  /// No description provided for @diaryCatalogCWDesafioPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encarou a pressão do dia como um desafio?'**
  String get diaryCatalogCWDesafioPrompt;

  /// No description provided for @diaryCatalogCWAmeacaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encarou como ameaça'**
  String get diaryCatalogCWAmeacaLabel;

  /// No description provided for @diaryCatalogCWAmeacaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu a pressão do dia como uma ameaça?'**
  String get diaryCatalogCWAmeacaPrompt;

  /// No description provided for @diaryCatalogCWControleLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'No controle'**
  String get diaryCatalogCWControleLabel;

  /// No description provided for @diaryCatalogCWControlePrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu que estava no controle do seu dia?'**
  String get diaryCatalogCWControlePrompt;

  /// No description provided for @diaryCatalogCWEficaciaLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confiança em si'**
  String get diaryCatalogCWEficaciaLabel;

  /// No description provided for @diaryCatalogCWEficaciaPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu capaz de dar conta do que precisava?'**
  String get diaryCatalogCWEficaciaPrompt;

  /// No description provided for @diaryCatalogCWFluxoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estado de fluxo'**
  String get diaryCatalogCWFluxoLabel;

  /// No description provided for @diaryCatalogCWFluxoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ficou imerso em algo sem ver o tempo passar?'**
  String get diaryCatalogCWFluxoPrompt;

  /// No description provided for @diaryCatalogCWConcentraLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dificuldade de concentração'**
  String get diaryCatalogCWConcentraLabel;

  /// No description provided for @diaryCatalogCWConcentraPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve dificuldade para se concentrar?'**
  String get diaryCatalogCWConcentraPrompt;

  /// No description provided for @diaryCatalogCWProgressoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avançou em algo importante'**
  String get diaryCatalogCWProgressoLabel;

  /// No description provided for @diaryCatalogCWProgressoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fez progresso em algo que importa para você?'**
  String get diaryCatalogCWProgressoPrompt;

  /// No description provided for @diaryCatalogCWRealizacaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sensação de realização'**
  String get diaryCatalogCWRealizacaoLabel;

  /// No description provided for @diaryCatalogCWRealizacaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Terminou o dia com sensação de dever cumprido?'**
  String get diaryCatalogCWRealizacaoPrompt;

  /// No description provided for @diaryCatalogCWPropositoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Senso de propósito'**
  String get diaryCatalogCWPropositoLabel;

  /// No description provided for @diaryCatalogCWPropositoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sentiu que o seu dia teve um propósito?'**
  String get diaryCatalogCWPropositoPrompt;

  /// No description provided for @diaryCatalogCWOtimismoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Otimismo'**
  String get diaryCatalogCWOtimismoLabel;

  /// No description provided for @diaryCatalogCWOtimismoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu otimista e positivo?'**
  String get diaryCatalogCWOtimismoPrompt;

  /// No description provided for @diaryCatalogCWDepressaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sintomas de depressão'**
  String get diaryCatalogCWDepressaoLabel;

  /// No description provided for @diaryCatalogCWDepressaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve sintomas de depressão, como vazio ou falta de prazer nas coisas?'**
  String get diaryCatalogCWDepressaoPrompt;

  /// No description provided for @diaryCatalogCWRelacaoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Relacionamento'**
  String get diaryCatalogCWRelacaoLabel;

  /// No description provided for @diaryCatalogCWRelacaoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Teve um bom momento com quem você ama?'**
  String get diaryCatalogCWRelacaoPrompt;

  /// No description provided for @diaryCatalogCWEsgotadoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Socialmente esgotado'**
  String get diaryCatalogCWEsgotadoLabel;

  /// No description provided for @diaryCatalogCWEsgotadoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Se sentiu cansado de tanta gente e conversa?'**
  String get diaryCatalogCWEsgotadoPrompt;

  /// No description provided for @diaryCatalogCWIsoladoLabel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Isolamento'**
  String get diaryCatalogCWIsoladoLabel;

  /// No description provided for @diaryCatalogCWIsoladoPrompt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passou o dia sem contato com outras pessoas?'**
  String get diaryCatalogCWIsoladoPrompt;

  /// No description provided for @diaryUiCouldNotHearYouYouCanTypeBelow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível ouvir. Você pode escrever abaixo.'**
  String get diaryUiCouldNotHearYouYouCanTypeBelow;

  /// No description provided for @diaryUiSpeechIsUnavailableOrPermissionWasDeniedYouCanType.
  ///
  /// In pt_BR, this message translates to:
  /// **'A fala não está disponível ou a permissão foi negada. Você pode escrever.'**
  String get diaryUiSpeechIsUnavailableOrPermissionWasDeniedYouCanType;

  /// No description provided for @diaryUiCouldNotStartSpeechYouCanType.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível iniciar a fala. Você pode escrever.'**
  String get diaryUiCouldNotStartSpeechYouCanType;

  /// No description provided for @diaryUiCouldNotInterpretThisTryAgainYourTextIsStillHere.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível interpretar. Tente novamente. Seu texto está salvo aqui.'**
  String get diaryUiCouldNotInterpretThisTryAgainYourTextIsStillHere;

  /// No description provided for @diaryUiRecordWithAI.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar com a IA'**
  String get diaryUiRecordWithAI;

  /// No description provided for @diaryUiTellUsAboutYourDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conte como foi o seu dia.'**
  String get diaryUiTellUsAboutYourDay;

  /// No description provided for @diaryUiReviewBeforeAdding.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira antes de adicionar.'**
  String get diaryUiReviewBeforeAdding;

  /// No description provided for @diaryUiAICanMakeMistakesReviewTheEntriesAndRemoveAnythingThatDidNotHappen.
  ///
  /// In pt_BR, this message translates to:
  /// **'A IA pode errar. Revise os registros e remova o que não aconteceu.'**
  String
  get diaryUiAICanMakeMistakesReviewTheEntriesAndRemoveAnythingThatDidNotHappen;

  /// No description provided for @diaryUiIHad2CoffeesAndWalkedFor20Minutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomei 2 cafés e caminhei por 20 minutos…'**
  String get diaryUiIHad2CoffeesAndWalkedFor20Minutes;

  /// No description provided for @diaryUiStopListening.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parar de ouvir'**
  String get diaryUiStopListening;

  /// No description provided for @diaryUiSpeak.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falar'**
  String get diaryUiSpeak;

  /// No description provided for @diaryUiNoEntriesIdentifiedTryDescribingItDifferently.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum registro identificado. Tente descrever de outra forma.'**
  String get diaryUiNoEntriesIdentifiedTryDescribingItDifferently;

  /// No description provided for @diaryUiRemove.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remover'**
  String get diaryUiRemove;

  /// No description provided for @diaryUiReviewEntries.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revisar registros'**
  String get diaryUiReviewEntries;

  /// No description provided for @diaryUiAddToDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar ao dia'**
  String get diaryUiAddToDay;

  /// No description provided for @diaryUiCouldNotSaveTryAgain.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Tente novamente.'**
  String get diaryUiCouldNotSaveTryAgain;

  /// No description provided for @diaryUiWhatToTrack.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que acompanhar'**
  String get diaryUiWhatToTrack;

  /// No description provided for @diaryUiRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get diaryUiRetry;

  /// No description provided for @diaryUiAll.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todos'**
  String get diaryUiAll;

  /// No description provided for @diaryUiCreateYourHabit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar o seu hábito'**
  String get diaryUiCreateYourHabit;

  /// No description provided for @diaryUiSave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar'**
  String get diaryUiSave;

  /// No description provided for @diaryUiCouldNotCreateThisHabitTryAgain.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível criar o hábito. Tente novamente.'**
  String get diaryUiCouldNotCreateThisHabitTryAgain;

  /// No description provided for @diaryUiWhatWouldYouLikeToTrack.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você quer acompanhar?'**
  String get diaryUiWhatWouldYouLikeToTrack;

  /// No description provided for @diaryUiHabitName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nome do hábito'**
  String get diaryUiHabitName;

  /// No description provided for @diaryUiResponseType.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como responder'**
  String get diaryUiResponseType;

  /// No description provided for @diaryUiYesOrNo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sim ou não'**
  String get diaryUiYesOrNo;

  /// No description provided for @diaryUiQuantity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Quantidade'**
  String get diaryUiQuantity;

  /// No description provided for @diaryUiUnitMlMinTimes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Unidade (ml, min, vezes…)'**
  String get diaryUiUnitMlMinTimes;

  /// No description provided for @diaryUiCreateHabit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar hábito'**
  String get diaryUiCreateHabit;

  /// No description provided for @diaryUiYourChapters.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus capítulos'**
  String get diaryUiYourChapters;

  /// No description provided for @diaryUiYourChaptersWillAppearAsYouRecordYourDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus capítulos vão aparecer conforme você registra seus dias.'**
  String get diaryUiYourChaptersWillAppearAsYouRecordYourDays;

  /// No description provided for @diaryUiChapter.
  ///
  /// In pt_BR, this message translates to:
  /// **'Capítulo'**
  String get diaryUiChapter;

  /// No description provided for @diaryUiByTheNumbers.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em números'**
  String get diaryUiByTheNumbers;

  /// No description provided for @diaryUiRecordedDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dias registrados'**
  String get diaryUiRecordedDays;

  /// No description provided for @diaryUiMoments.
  ///
  /// In pt_BR, this message translates to:
  /// **'Momentos'**
  String get diaryUiMoments;

  /// No description provided for @diaryUiAchievements.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conquistas'**
  String get diaryUiAchievements;

  /// No description provided for @diaryUiCouldNotAttachThePhotoUseAJPGPNGUpTo2MB.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível adicionar a foto. Use uma imagem JPG/PNG de até 2 MB.'**
  String get diaryUiCouldNotAttachThePhotoUseAJPGPNGUpTo2MB;

  /// No description provided for @diaryUiEnterAName.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informe o nome.'**
  String get diaryUiEnterAName;

  /// No description provided for @diaryUiCheckTheNutritionValues.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira os valores nutricionais.'**
  String get diaryUiCheckTheNutritionValues;

  /// No description provided for @diaryUiDeleteEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Excluir registro'**
  String get diaryUiDeleteEntry;

  /// No description provided for @diaryUiWhatDidYouEat.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu?'**
  String get diaryUiWhatDidYouEat;

  /// No description provided for @diaryUiFindAMeal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar refeição'**
  String get diaryUiFindAMeal;

  /// No description provided for @diaryUiFoodsAndAmounts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alimentos e quantidades'**
  String get diaryUiFoodsAndAmounts;

  /// No description provided for @diaryUiNutrition.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informações nutricionais'**
  String get diaryUiNutrition;

  /// No description provided for @diaryUiValuesEnteredByYouOrFromTheSelectedMealAdjustForYourPortion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Valores informados por você ou pela refeição escolhida. Ajuste conforme a porção.'**
  String get diaryUiValuesEnteredByYouOrFromTheSelectedMealAdjustForYourPortion;

  /// No description provided for @diaryUiProteinG.
  ///
  /// In pt_BR, this message translates to:
  /// **'Proteína (g)'**
  String get diaryUiProteinG;

  /// No description provided for @diaryUiCarbsG.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carboidratos (g)'**
  String get diaryUiCarbsG;

  /// No description provided for @diaryUiFatG.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gordura (g)'**
  String get diaryUiFatG;

  /// No description provided for @diaryUiRemovePhoto.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remover foto'**
  String get diaryUiRemovePhoto;

  /// No description provided for @diaryUiTakeAPhoto.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tirar foto'**
  String get diaryUiTakeAPhoto;

  /// No description provided for @diaryUiGallery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Galeria'**
  String get diaryUiGallery;

  /// No description provided for @diaryUiEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro'**
  String get diaryUiEntry;

  /// No description provided for @diaryUiDetails.
  ///
  /// In pt_BR, this message translates to:
  /// **'Detalhes'**
  String get diaryUiDetails;

  /// No description provided for @diaryUiTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Horário'**
  String get diaryUiTime;

  /// No description provided for @diaryUiDone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Concluir'**
  String get diaryUiDone;

  /// No description provided for @diaryUiSearchFoods.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar alimentos'**
  String get diaryUiSearchFoods;

  /// No description provided for @diaryUiYourAccountChangedReopenTheDiary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua conta mudou. Abra o Diário novamente.'**
  String get diaryUiYourAccountChangedReopenTheDiary;

  /// No description provided for @diaryUiDaySaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia salvo · {count, plural, =0{0 registros} one{1 registro} other{{count} registros}}'**
  String diaryUiDaySaved(int count);

  /// No description provided for @diaryUiTimeline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Linha do tempo'**
  String get diaryUiTimeline;

  /// No description provided for @diaryUiDiary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Diário'**
  String get diaryUiDiary;

  /// No description provided for @diaryUiWhatHappenedToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que aconteceu hoje?'**
  String get diaryUiWhatHappenedToday;

  /// No description provided for @diaryUiWhatHappenedYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que aconteceu ontem?'**
  String get diaryUiWhatHappenedYesterday;

  /// No description provided for @diaryUiToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hoje'**
  String get diaryUiToday;

  /// No description provided for @diaryUiYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ontem'**
  String get diaryUiYesterday;

  /// No description provided for @diaryUiMoments2.
  ///
  /// In pt_BR, this message translates to:
  /// **'momentos'**
  String get diaryUiMoments2;

  /// No description provided for @diaryUiYourDayBeginsWithAnEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu dia começa com um registro.'**
  String get diaryUiYourDayBeginsWithAnEntry;

  /// No description provided for @diaryUiNotes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Notas'**
  String get diaryUiNotes;

  /// No description provided for @diaryUiYouCanEditThePast7Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você pode editar os últimos 7 dias.'**
  String get diaryUiYouCanEditThePast7Days;

  /// No description provided for @diaryUiCouldNotSavePleaseTryAgain.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Tente novamente.'**
  String get diaryUiCouldNotSavePleaseTryAgain;

  /// No description provided for @diaryUiYourDiary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu Diário'**
  String get diaryUiYourDiary;

  /// No description provided for @diaryUiThisDayIsReadOnly.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este dia está fechado para edição.'**
  String get diaryUiThisDayIsReadOnly;

  /// No description provided for @diaryUiThisDayChangedElsewhereCloseAndRefreshBeforeSaving.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este dia foi alterado em outro lugar. Feche e atualize antes de salvar.'**
  String get diaryUiThisDayChangedElsewhereCloseAndRefreshBeforeSaving;

  /// No description provided for @diaryUiCouldNotSaveYourDraftIsStillHere.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Seu rascunho continua aqui.'**
  String get diaryUiCouldNotSaveYourDraftIsStillHere;

  /// No description provided for @diaryUiYourHabits.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus hábitos'**
  String get diaryUiYourHabits;

  /// No description provided for @diaryUiOf.
  ///
  /// In pt_BR, this message translates to:
  /// **'de'**
  String get diaryUiOf;

  /// No description provided for @diaryUiAddHabit.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar hábito'**
  String get diaryUiAddHabit;

  /// No description provided for @diaryUiHowWasYourDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como foi o dia'**
  String get diaryUiHowWasYourDay;

  /// No description provided for @diaryUiHowWasYourDay2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como foi o seu dia'**
  String get diaryUiHowWasYourDay2;

  /// No description provided for @diaryUiMoodEnergyStressAndASentence.
  ///
  /// In pt_BR, this message translates to:
  /// **'Humor, disposição, estresse e uma frase'**
  String get diaryUiMoodEnergyStressAndASentence;

  /// No description provided for @diaryUiThisDayIsClosedYouCanEditUpTo7DaysLater.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este dia já fechou. Dá para mudar só até 7 dias depois.'**
  String get diaryUiThisDayIsClosedYouCanEditUpTo7DaysLater;

  /// No description provided for @diaryUiRecord.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registrar'**
  String get diaryUiRecord;

  /// No description provided for @diaryUiCouldNotSaveYourChangesAreKeptHereRetryOrDiscardToLeave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Suas alterações continuam aqui. Tente novamente ou descarte para sair.'**
  String get diaryUiCouldNotSaveYourChangesAreKeptHereRetryOrDiscardToLeave;

  /// No description provided for @diaryUiDiscard.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descartar'**
  String get diaryUiDiscard;

  /// No description provided for @diaryUiNo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não'**
  String get diaryUiNo;

  /// No description provided for @diaryUiYes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sim'**
  String get diaryUiYes;

  /// No description provided for @diaryUiAnswer.
  ///
  /// In pt_BR, this message translates to:
  /// **'Responder'**
  String get diaryUiAnswer;

  /// No description provided for @diaryUiASentenceAboutYourDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Uma frase sobre o dia'**
  String get diaryUiASentenceAboutYourDay;

  /// No description provided for @diaryUiOnlyYouCanSeeThisHowWasYourDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Só você vê. Como foi seu dia?'**
  String get diaryUiOnlyYouCanSeeThisHowWasYourDay;

  /// No description provided for @diaryUiTellUsAboutYourDayReviewBeforeSaving.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conte como foi. Ela marca tudo aqui para você.'**
  String get diaryUiTellUsAboutYourDayReviewBeforeSaving;

  /// No description provided for @diaryUiWrite.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escrever'**
  String get diaryUiWrite;

  /// No description provided for @diaryUiDidNotHappen.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não aconteceu'**
  String get diaryUiDidNotHappen;

  /// No description provided for @diaryValueRecorded.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feito'**
  String get diaryValueRecorded;

  /// No description provided for @diaryValueDidNotHappen.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não aconteceu'**
  String get diaryValueDidNotHappen;

  /// No description provided for @diaryValueTimes.
  ///
  /// In pt_BR, this message translates to:
  /// **'vezes'**
  String get diaryValueTimes;

  /// No description provided for @diaryValueCups.
  ///
  /// In pt_BR, this message translates to:
  /// **'xícaras'**
  String get diaryValueCups;

  /// No description provided for @diaryValueMeals.
  ///
  /// In pt_BR, this message translates to:
  /// **'refeições'**
  String get diaryValueMeals;

  /// No description provided for @diaryValueOutOfTen.
  ///
  /// In pt_BR, this message translates to:
  /// **'de 10'**
  String get diaryValueOutOfTen;

  /// No description provided for @diaryPortionLight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leve'**
  String get diaryPortionLight;

  /// No description provided for @diaryPortionNormal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Normal'**
  String get diaryPortionNormal;

  /// No description provided for @diaryPortionHeavy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pesado'**
  String get diaryPortionHeavy;

  /// No description provided for @diaryLoadFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar o Diário. Tente novamente.'**
  String get diaryLoadFailed;

  /// No description provided for @diaryFatAbbreviation.
  ///
  /// In pt_BR, this message translates to:
  /// **'G'**
  String get diaryFatAbbreviation;

  /// No description provided for @diaryDateRange.
  ///
  /// In pt_BR, this message translates to:
  /// **'{start} a {end}'**
  String diaryDateRange(String start, String end);

  /// No description provided for @diaryCatalogSearch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar entre {count}'**
  String diaryCatalogSearch(int count);

  /// No description provided for @diaryChooseCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha entre {count}'**
  String diaryChooseCount(int count);

  /// No description provided for @diaryGroupFood.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alimentação'**
  String get diaryGroupFood;

  /// No description provided for @diaryGroupSelfCare.
  ///
  /// In pt_BR, this message translates to:
  /// **'Autocuidado'**
  String get diaryGroupSelfCare;

  /// No description provided for @diaryGroupDrinks.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bebidas'**
  String get diaryGroupDrinks;

  /// No description provided for @diaryGroupMentalWellBeing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bem-estar mental'**
  String get diaryGroupMentalWellBeing;

  /// No description provided for @diaryGroupSubstancesAndMedication.
  ///
  /// In pt_BR, this message translates to:
  /// **'Drogas e medicação'**
  String get diaryGroupSubstancesAndMedication;

  /// No description provided for @diaryGroupMovement.
  ///
  /// In pt_BR, this message translates to:
  /// **'Movimento'**
  String get diaryGroupMovement;

  /// No description provided for @diaryGroupRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação'**
  String get diaryGroupRecovery;

  /// No description provided for @diaryGroupMeals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refeições'**
  String get diaryGroupMeals;

  /// No description provided for @diaryGroupRoutineAndLeisure.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rotina e lazer'**
  String get diaryGroupRoutineAndLeisure;

  /// No description provided for @diaryGroupHealth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saúde'**
  String get diaryGroupHealth;

  /// No description provided for @diaryGroupHealthAndSymptoms.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saúde e sintomas'**
  String get diaryGroupHealthAndSymptoms;

  /// No description provided for @diaryGroupHormonalHealth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saúde hormonal'**
  String get diaryGroupHormonalHealth;

  /// No description provided for @diaryGroupSleepAndRhythm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sono e ritmo'**
  String get diaryGroupSleepAndRhythm;

  /// No description provided for @diaryGroupSupplements.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suplementos'**
  String get diaryGroupSupplements;

  /// No description provided for @diaryGroupScreensAndFocus.
  ///
  /// In pt_BR, this message translates to:
  /// **'Telas e foco'**
  String get diaryGroupScreensAndFocus;

  /// No description provided for @diaryGroupYourHabits.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus hábitos'**
  String get diaryGroupYourHabits;

  /// No description provided for @diaryScaleAcordou0.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito cansado'**
  String get diaryScaleAcordou0;

  /// No description provided for @diaryScaleAcordou1.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cansado'**
  String get diaryScaleAcordou1;

  /// No description provided for @diaryScaleAcordou2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ok'**
  String get diaryScaleAcordou2;

  /// No description provided for @diaryScaleAcordou3.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bem'**
  String get diaryScaleAcordou3;

  /// No description provided for @diaryScaleAcordou4.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ótimo'**
  String get diaryScaleAcordou4;

  /// No description provided for @diaryScaleHumor0.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito mal'**
  String get diaryScaleHumor0;

  /// No description provided for @diaryScaleHumor1.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mal'**
  String get diaryScaleHumor1;

  /// No description provided for @diaryScaleHumor2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Neutro'**
  String get diaryScaleHumor2;

  /// No description provided for @diaryScaleHumor3.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bem'**
  String get diaryScaleHumor3;

  /// No description provided for @diaryScaleHumor4.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito bem'**
  String get diaryScaleHumor4;

  /// No description provided for @diaryScaleEnergia0.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem energia'**
  String get diaryScaleEnergia0;

  /// No description provided for @diaryScaleEnergia1.
  ///
  /// In pt_BR, this message translates to:
  /// **'Baixa'**
  String get diaryScaleEnergia1;

  /// No description provided for @diaryScaleEnergia2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ok'**
  String get diaryScaleEnergia2;

  /// No description provided for @diaryScaleEnergia3.
  ///
  /// In pt_BR, this message translates to:
  /// **'Boa'**
  String get diaryScaleEnergia3;

  /// No description provided for @diaryScaleEnergia4.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muita'**
  String get diaryScaleEnergia4;

  /// No description provided for @diaryScaleEstresse0.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito alto'**
  String get diaryScaleEstresse0;

  /// No description provided for @diaryScaleEstresse1.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alto'**
  String get diaryScaleEstresse1;

  /// No description provided for @diaryScaleEstresse2.
  ///
  /// In pt_BR, this message translates to:
  /// **'Médio'**
  String get diaryScaleEstresse2;

  /// No description provided for @diaryScaleEstresse3.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pouco'**
  String get diaryScaleEstresse3;

  /// No description provided for @diaryScaleEstresse4.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum'**
  String get diaryScaleEstresse4;

  /// No description provided for @diaryReferenceLettuce.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alface'**
  String get diaryReferenceLettuce;

  /// No description provided for @diaryReferenceRice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Arroz'**
  String get diaryReferenceRice;

  /// No description provided for @diaryReferenceWhiteRice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Arroz branco'**
  String get diaryReferenceWhiteRice;

  /// No description provided for @diaryReferenceFries.
  ///
  /// In pt_BR, this message translates to:
  /// **'Batata frita'**
  String get diaryReferenceFries;

  /// No description provided for @diaryReferenceShoestringPotatoes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Batata palha'**
  String get diaryReferenceShoestringPotatoes;

  /// No description provided for @diaryReferenceSweetPotato.
  ///
  /// In pt_BR, this message translates to:
  /// **'Batata-doce'**
  String get diaryReferenceSweetPotato;

  /// No description provided for @diaryReferenceSteakWithOnions.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bife acebolado'**
  String get diaryReferenceSteakWithOnions;

  /// No description provided for @diaryReferenceCarrotCakeWithFrosting.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bolo de cenoura com cobertura'**
  String get diaryReferenceCarrotCakeWithFrosting;

  /// No description provided for @diaryReferenceBroccoli.
  ///
  /// In pt_BR, this message translates to:
  /// **'Brócolis'**
  String get diaryReferenceBroccoli;

  /// No description provided for @diaryReferenceCoffee.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café'**
  String get diaryReferenceCoffee;

  /// No description provided for @diaryReferenceCoffeeWithMilk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café com leite'**
  String get diaryReferenceCoffeeWithMilk;

  /// No description provided for @diaryReferenceUnsweetenedCoffee.
  ///
  /// In pt_BR, this message translates to:
  /// **'Café sem açúcar'**
  String get diaryReferenceUnsweetenedCoffee;

  /// No description provided for @diaryReferenceSautedCollardGreens.
  ///
  /// In pt_BR, this message translates to:
  /// **'Couve refogada'**
  String get diaryReferenceSautedCollardGreens;

  /// No description provided for @diaryReferenceCouscousWithButter.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuscuz com manteiga'**
  String get diaryReferenceCouscousWithButter;

  /// No description provided for @diaryReferenceToastedCassavaFlour.
  ///
  /// In pt_BR, this message translates to:
  /// **'Farofa'**
  String get diaryReferenceToastedCassavaFlour;

  /// No description provided for @diaryReferenceBeans.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feijão'**
  String get diaryReferenceBeans;

  /// No description provided for @diaryReferenceBlackBeans.
  ///
  /// In pt_BR, this message translates to:
  /// **'Feijão preto'**
  String get diaryReferenceBlackBeans;

  /// No description provided for @diaryReferenceGrilledChicken.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frango grelhado'**
  String get diaryReferenceGrilledChicken;

  /// No description provided for @diaryReferenceBerries.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frutas vermelhas'**
  String get diaryReferenceBerries;

  /// No description provided for @diaryReferenceGinger.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gengibre'**
  String get diaryReferenceGinger;

  /// No description provided for @diaryReferenceBurger.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hambúrguer'**
  String get diaryReferenceBurger;

  /// No description provided for @diaryReferencePlainYogurt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Iogurte natural'**
  String get diaryReferencePlainYogurt;

  /// No description provided for @diaryReferenceOrange.
  ///
  /// In pt_BR, this message translates to:
  /// **'Laranja'**
  String get diaryReferenceOrange;

  /// No description provided for @diaryReferenceVegetables.
  ///
  /// In pt_BR, this message translates to:
  /// **'Legumes'**
  String get diaryReferenceVegetables;

  /// No description provided for @diaryReferenceLemon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Limão'**
  String get diaryReferenceLemon;

  /// No description provided for @diaryReferencePasta.
  ///
  /// In pt_BR, this message translates to:
  /// **'Macarrão'**
  String get diaryReferencePasta;

  /// No description provided for @diaryReferencePapaya.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mamão'**
  String get diaryReferencePapaya;

  /// No description provided for @diaryReferenceApple.
  ///
  /// In pt_BR, this message translates to:
  /// **'Maçã'**
  String get diaryReferenceApple;

  /// No description provided for @diaryReferenceSauce.
  ///
  /// In pt_BR, this message translates to:
  /// **'Molho'**
  String get diaryReferenceSauce;

  /// No description provided for @diaryReferenceMeatSauce.
  ///
  /// In pt_BR, this message translates to:
  /// **'Molho de carne'**
  String get diaryReferenceMeatSauce;

  /// No description provided for @diaryReferenceStrawberry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Morango'**
  String get diaryReferenceStrawberry;

  /// No description provided for @diaryReferenceOmelet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Omelete'**
  String get diaryReferenceOmelet;

  /// No description provided for @diaryReferenceBoiledEgg.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovo cozido'**
  String get diaryReferenceBoiledEgg;

  /// No description provided for @diaryReferenceFriedEgg.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovo frito'**
  String get diaryReferenceFriedEgg;

  /// No description provided for @diaryReferenceScrambledEggs.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ovos mexidos'**
  String get diaryReferenceScrambledEggs;

  /// No description provided for @diaryReferenceCucumber.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pepino'**
  String get diaryReferenceCucumber;

  /// No description provided for @diaryReferenceCalabreseSausagePizza.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pizza de calabresa'**
  String get diaryReferenceCalabreseSausagePizza;

  /// No description provided for @diaryReferenceBrazilianCheeseBread.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pão de queijo'**
  String get diaryReferenceBrazilianCheeseBread;

  /// No description provided for @diaryReferenceBreadRollWithButter.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pão francês com manteiga'**
  String get diaryReferenceBreadRollWithButter;

  /// No description provided for @diaryReferenceWholeWheatBread.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pão integral'**
  String get diaryReferenceWholeWheatBread;

  /// No description provided for @diaryReferenceFreshWhiteCheese.
  ///
  /// In pt_BR, this message translates to:
  /// **'Queijo branco'**
  String get diaryReferenceFreshWhiteCheese;

  /// No description provided for @diaryReferenceCoalhoCheese.
  ///
  /// In pt_BR, this message translates to:
  /// **'Queijo coalho'**
  String get diaryReferenceCoalhoCheese;

  /// No description provided for @diaryReferenceGratedCheese.
  ///
  /// In pt_BR, this message translates to:
  /// **'Queijo ralado'**
  String get diaryReferenceGratedCheese;

  /// No description provided for @diaryReferenceTomatoSalad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salada com tomate'**
  String get diaryReferenceTomatoSalad;

  /// No description provided for @diaryReferenceGreenSalad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salada verde'**
  String get diaryReferenceGreenSalad;

  /// No description provided for @diaryReferenceGrilledSalmon.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salmão grelhado'**
  String get diaryReferenceGrilledSalmon;

  /// No description provided for @diaryReferenceFreshSandwich.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sanduíche natural'**
  String get diaryReferenceFreshSandwich;

  /// No description provided for @diaryReferenceSoySauce.
  ///
  /// In pt_BR, this message translates to:
  /// **'Shoyu'**
  String get diaryReferenceSoySauce;

  /// No description provided for @diaryReferencePumpkinSoup.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sopa de abóbora'**
  String get diaryReferencePumpkinSoup;

  /// No description provided for @diaryReferenceBeefStroganoff.
  ///
  /// In pt_BR, this message translates to:
  /// **'Strogonoff de carne'**
  String get diaryReferenceBeefStroganoff;

  /// No description provided for @diaryReferenceJuice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suco'**
  String get diaryReferenceJuice;

  /// No description provided for @diaryReferenceAssortedSushi.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sushi variado'**
  String get diaryReferenceAssortedSushi;

  /// No description provided for @diaryReferenceTapiocaWithEgg.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tapioca com ovo'**
  String get diaryReferenceTapiocaWithEgg;

  /// No description provided for @diaryReferenceToast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Torrada'**
  String get diaryReferenceToast;

  /// No description provided for @diaryReferenceGrapes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Uvas'**
  String get diaryReferenceGrapes;

  /// No description provided for @diaryReference1Spoonful.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 colher'**
  String get diaryReference1Spoonful;

  /// No description provided for @diaryReference1Slice.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 fatia'**
  String get diaryReference1Slice;

  /// No description provided for @diaryReference1Egg.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 ovo'**
  String get diaryReference1Egg;

  /// No description provided for @diaryReference1Piece.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 unidade'**
  String get diaryReference1Piece;

  /// No description provided for @diaryReference1Cup.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 xícara'**
  String get diaryReference1Cup;

  /// No description provided for @diaryReference10Pieces.
  ///
  /// In pt_BR, this message translates to:
  /// **'10 peças'**
  String get diaryReference10Pieces;

  /// No description provided for @diaryReference2Slices.
  ///
  /// In pt_BR, this message translates to:
  /// **'2 fatias'**
  String get diaryReference2Slices;

  /// No description provided for @diaryReference2Eggs.
  ///
  /// In pt_BR, this message translates to:
  /// **'2 ovos'**
  String get diaryReference2Eggs;

  /// No description provided for @diaryReference2Pieces.
  ///
  /// In pt_BR, this message translates to:
  /// **'2 unidades'**
  String get diaryReference2Pieces;

  /// No description provided for @diaryReference3Slices.
  ///
  /// In pt_BR, this message translates to:
  /// **'3 fatias'**
  String get diaryReference3Slices;

  /// No description provided for @diaryReference3Eggs.
  ///
  /// In pt_BR, this message translates to:
  /// **'3 ovos'**
  String get diaryReference3Eggs;

  /// No description provided for @diaryReference3Pieces.
  ///
  /// In pt_BR, this message translates to:
  /// **'3 unidades'**
  String get diaryReference3Pieces;

  /// No description provided for @diaryReference4Segments.
  ///
  /// In pt_BR, this message translates to:
  /// **'4 gomos'**
  String get diaryReference4Segments;

  /// No description provided for @diaryReference4Pieces.
  ///
  /// In pt_BR, this message translates to:
  /// **'4 unidades'**
  String get diaryReference4Pieces;

  /// No description provided for @diaryReferenceTheBeginning.
  ///
  /// In pt_BR, this message translates to:
  /// **'O começo'**
  String get diaryReferenceTheBeginning;

  /// No description provided for @diaryReferenceTheBandLearnsWhoYouAreOver11DaysHrvRangedFrom54To66MsThatIsWhereYourBaselineBegins.
  ///
  /// In pt_BR, this message translates to:
  /// **'A pulseira aprende quem você é. Em 11 dias a VFC ficou entre 54 e 66 ms. É daí que nasce o seu normal.'**
  String
  get diaryReferenceTheBandLearnsWhoYouAreOver11DaysHrvRangedFrom54To66MsThatIsWhereYourBaselineBegins;

  /// No description provided for @diaryReferenceSep11ToSep2111Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'11 set a 21 set · 11 dias'**
  String get diaryReferenceSep11ToSep2111Days;

  /// No description provided for @diaryReferenceAverageHrv.
  ///
  /// In pt_BR, this message translates to:
  /// **'VFC média'**
  String get diaryReferenceAverageHrv;

  /// No description provided for @diaryReferenceWorkouts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos'**
  String get diaryReferenceWorkouts;

  /// No description provided for @diaryReferenceSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sono'**
  String get diaryReferenceSleep;

  /// No description provided for @diaryReferenceYouSleepBetterAround11Pm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você dorme melhor perto das 23h'**
  String get diaryReferenceYouSleepBetterAround11Pm;

  /// No description provided for @diaryReferenceSep18ByndLearned.
  ///
  /// In pt_BR, this message translates to:
  /// **'18 set · A BYND aprendeu'**
  String get diaryReferenceSep18ByndLearned;

  /// No description provided for @diaryReferenceDay1StartedWithTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia 1: começou com a pulseira'**
  String get diaryReferenceDay1StartedWithTheBand;

  /// No description provided for @diaryReferenceSep11Milestone.
  ///
  /// In pt_BR, this message translates to:
  /// **'11 set · Marco'**
  String get diaryReferenceSep11Milestone;

  /// No description provided for @diaryReferenceTheCold.
  ///
  /// In pt_BR, this message translates to:
  /// **'O resfriado'**
  String get diaryReferenceTheCold;

  /// No description provided for @diaryReferenceYourBodyGaveAWarningTwoDaysEarlierBreathingRoseOnTheNightsOfSep23And24YourThroatOnlyF.
  ///
  /// In pt_BR, this message translates to:
  /// **'O corpo avisou dois dias antes. A respiração subiu nas noites de 23 e 24/09; a garganta só arranhou em 25/09. Cinco dias sem treino.'**
  String
  get diaryReferenceYourBodyGaveAWarningTwoDaysEarlierBreathingRoseOnTheNightsOfSep23And24YourThroatOnlyF;

  /// No description provided for @diaryReferenceSep22ToSep298Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'22 set a 29 set · 8 dias'**
  String get diaryReferenceSep22ToSep298Days;

  /// No description provided for @diaryReferenceBreathing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Respiração'**
  String get diaryReferenceBreathing;

  /// No description provided for @diaryReference164Rpm.
  ///
  /// In pt_BR, this message translates to:
  /// **'16,4rpm'**
  String get diaryReference164Rpm;

  /// No description provided for @diaryReferenceRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação'**
  String get diaryReferenceRecovery;

  /// No description provided for @diaryReferenceNoTraining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem treino'**
  String get diaryReferenceNoTraining;

  /// No description provided for @diaryReference5Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'5dias'**
  String get diaryReference5Days;

  /// No description provided for @diaryReferenceBestNight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Melhor noite'**
  String get diaryReferenceBestNight;

  /// No description provided for @diaryReferenceSep28.
  ///
  /// In pt_BR, this message translates to:
  /// **'28 set'**
  String get diaryReferenceSep28;

  /// No description provided for @diaryReferenceColdSpotted2DaysEarlier.
  ///
  /// In pt_BR, this message translates to:
  /// **'Resfriado, visto 2 dias antes'**
  String get diaryReferenceColdSpotted2DaysEarlier;

  /// No description provided for @diaryReferenceSep23ToSep29Event.
  ///
  /// In pt_BR, this message translates to:
  /// **'23 set a 29 set · Evento'**
  String get diaryReferenceSep23ToSep29Event;

  /// No description provided for @diaryReferenceBackStronger.
  ///
  /// In pt_BR, this message translates to:
  /// **'De volta, mais forte'**
  String get diaryReferenceBackStronger;

  /// No description provided for @diaryReferenceTheBestStretchOfTheTwoMonthsRecoveryReached91OnOct1ItOnlyFellOnAThursdayAfterWineThat.
  ///
  /// In pt_BR, this message translates to:
  /// **'A melhor fase dos dois meses. A recuperação chegou a 91 em 1 out. Só caiu numa quinta depois do vinho: foi quando a BYND achou esse padrão.'**
  String
  get diaryReferenceTheBestStretchOfTheTwoMonthsRecoveryReached91OnOct1ItOnlyFellOnAThursdayAfterWineThat;

  /// No description provided for @diaryReferenceSep30ToOct1516Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'30 set a 15 out · 16 dias'**
  String get diaryReferenceSep30ToOct1516Days;

  /// No description provided for @diaryReferenceBest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Melhor'**
  String get diaryReferenceBest;

  /// No description provided for @diaryReferenceRuns.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corridas'**
  String get diaryReferenceRuns;

  /// No description provided for @diaryReferenceNewPattern.
  ///
  /// In pt_BR, this message translates to:
  /// **'Padrão novo'**
  String get diaryReferenceNewPattern;

  /// No description provided for @diaryReferenceWine.
  ///
  /// In pt_BR, this message translates to:
  /// **'vinho'**
  String get diaryReferenceWine;

  /// No description provided for @diaryReferenceBestRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Melhor recuperação'**
  String get diaryReferenceBestRecovery;

  /// No description provided for @diaryReferenceOct1.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 out'**
  String get diaryReferenceOct1;

  /// No description provided for @diaryReference30DaysByndLearnedYourBaseline.
  ///
  /// In pt_BR, this message translates to:
  /// **'30 dias: a BYND aprendeu o seu normal'**
  String get diaryReference30DaysByndLearnedYourBaseline;

  /// No description provided for @diaryReferenceOct10Milestone.
  ///
  /// In pt_BR, this message translates to:
  /// **'10 out · Marco'**
  String get diaryReferenceOct10Milestone;

  /// No description provided for @diaryReferenceWednesdayWineTakesItsTollOnThursday.
  ///
  /// In pt_BR, this message translates to:
  /// **'O vinho de quarta cobra na quinta'**
  String get diaryReferenceWednesdayWineTakesItsTollOnThursday;

  /// No description provided for @diaryReferenceOct8ByndLearned.
  ///
  /// In pt_BR, this message translates to:
  /// **'8 out · A BYND aprendeu'**
  String get diaryReferenceOct8ByndLearned;

  /// No description provided for @diaryReferenceDeadlineWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'A semana de entrega'**
  String get diaryReferenceDeadlineWeek;

  /// No description provided for @diaryReferenceLittleSleepLotsOfCoffeeFourNightsPastMidnightAnd4CoffeesADayStressDoubledAndRecoveryF.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pouco sono, muito café. Quatro noites depois da meia-noite e 4 cafés por dia. O estresse dobrou e a recuperação caiu para 53.'**
  String
  get diaryReferenceLittleSleepLotsOfCoffeeFourNightsPastMidnightAnd4CoffeesADayStressDoubledAndRecoveryF;

  /// No description provided for @diaryReferenceOct16ToOct227Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'16 out a 22 out · 7 dias'**
  String get diaryReferenceOct16ToOct227Days;

  /// No description provided for @diaryReferenceStress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estresse'**
  String get diaryReferenceStress;

  /// No description provided for @diaryReferenceYourCycleIsRegularAt28Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu ciclo é regular, de 28 dias'**
  String get diaryReferenceYourCycleIsRegularAt28Days;

  /// No description provided for @diaryReferenceOct20ByndLearned.
  ///
  /// In pt_BR, this message translates to:
  /// **'20 out · A BYND aprendeu'**
  String get diaryReferenceOct20ByndLearned;

  /// No description provided for @diaryReferenceDeadlineWeekAtWork.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semana de entrega no trabalho'**
  String get diaryReferenceDeadlineWeekAtWork;

  /// No description provided for @diaryReferenceOct16ToOct20Event.
  ///
  /// In pt_BR, this message translates to:
  /// **'16 out a 20 out · Evento'**
  String get diaryReferenceOct16ToOct20Event;

  /// No description provided for @diaryReferenceThe14Km.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os 14 km'**
  String get diaryReferenceThe14Km;

  /// No description provided for @diaryReferenceRecordHrvAndYourLongestRunHrvReached73MsOnOct28ThenCameThreeHardWorkoutsInARowAndThe1.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recorde de VFC e a corrida mais longa. A VFC bateu 73 ms em 28 out. Depois vieram três treinos fortes seguidos e os 14 km, e a VFC caiu para 46 na quinta.'**
  String
  get diaryReferenceRecordHrvAndYourLongestRunHrvReached73MsOnOct28ThenCameThreeHardWorkoutsInARowAndThe1;

  /// No description provided for @diaryReferenceOct23ToNov514Days.
  ///
  /// In pt_BR, this message translates to:
  /// **'23 out a 5 nov · 14 dias'**
  String get diaryReferenceOct23ToNov514Days;

  /// No description provided for @diaryReferenceRecordHrv.
  ///
  /// In pt_BR, this message translates to:
  /// **'VFC recorde'**
  String get diaryReferenceRecordHrv;

  /// No description provided for @diaryReferenceRun.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corrida'**
  String get diaryReferenceRun;

  /// No description provided for @diaryReferenceOct28.
  ///
  /// In pt_BR, this message translates to:
  /// **'28 out'**
  String get diaryReferenceOct28;

  /// No description provided for @diaryReferenceLongestRun.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corrida mais longa'**
  String get diaryReferenceLongestRun;

  /// No description provided for @diaryReferenceNov4.
  ///
  /// In pt_BR, this message translates to:
  /// **'4 nov'**
  String get diaryReferenceNov4;

  /// No description provided for @diaryReferenceMostActiveDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia mais ativo'**
  String get diaryReferenceMostActiveDay;

  /// No description provided for @diaryReference21950Steps.
  ///
  /// In pt_BR, this message translates to:
  /// **'21.950passos'**
  String get diaryReference21950Steps;

  /// No description provided for @diaryReferenceNightsOnSchedule.
  ///
  /// In pt_BR, this message translates to:
  /// **'Noites no horário'**
  String get diaryReferenceNightsOnSchedule;

  /// No description provided for @diaryReferenceNov1.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 nov'**
  String get diaryReferenceNov1;

  /// No description provided for @diaryReference4Of8.
  ///
  /// In pt_BR, this message translates to:
  /// **'4de 8'**
  String get diaryReference4Of8;

  /// No description provided for @diaryReferenceThreeHardWorkoutsInARow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Três treinos fortes seguidos'**
  String get diaryReferenceThreeHardWorkoutsInARow;

  /// No description provided for @diaryReferenceNov3ToNov5Event.
  ///
  /// In pt_BR, this message translates to:
  /// **'3 nov a 5 nov · Evento'**
  String get diaryReferenceNov3ToNov5Event;

  /// No description provided for @diaryReferenceJoinedTheBedBy11PmChallenge.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrou no desafio “Deitar até 23h”'**
  String get diaryReferenceJoinedTheBedBy11PmChallenge;

  /// No description provided for @diaryReferenceNov1Milestone.
  ///
  /// In pt_BR, this message translates to:
  /// **'1 nov · Marco'**
  String get diaryReferenceNov1Milestone;

  /// No description provided for @diaryReferenceStressRisesWithShortSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'O estresse sobe com o sono curto'**
  String get diaryReferenceStressRisesWithShortSleep;

  /// No description provided for @diaryReferenceOct23ByndLearned.
  ///
  /// In pt_BR, this message translates to:
  /// **'23 out · A BYND aprendeu'**
  String get diaryReferenceOct23ByndLearned;

  /// No description provided for @diaryReferenceWokeUp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou'**
  String get diaryReferenceWokeUp;

  /// No description provided for @diaryReference7H42OfSleepScore82MeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'7h42 de sono · nota 82 · medido pela pulseira'**
  String get diaryReference7H42OfSleepScore82MeasuredByTheBand;

  /// No description provided for @diaryReferenceLightWorkoutMobilityAndStrength.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino leve · mobilidade e força'**
  String get diaryReferenceLightWorkoutMobilityAndStrength;

  /// No description provided for @diaryReference35MinLoad28MeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'35 min · carga 28 · medido pela pulseira'**
  String get diaryReference35MinLoad28MeasuredByTheBand;

  /// No description provided for @diaryReference74OutOf100ReadyToTrainMeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'74 de 100 · boa para treinar · medido pela pulseira'**
  String get diaryReference74OutOf100ReadyToTrainMeasuredByTheBand;

  /// No description provided for @diaryReferenceHalfwayToYourStepGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metade da meta de passos'**
  String get diaryReferenceHalfwayToYourStepGoal;

  /// No description provided for @diaryReference5000StepsMeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'5.000 passos · medido pela pulseira'**
  String get diaryReference5000StepsMeasuredByTheBand;

  /// No description provided for @diaryReferenceStressPeak.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pico de estresse'**
  String get diaryReferenceStressPeak;

  /// No description provided for @diaryReference57OutOf100After2HSittingMeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'57 de 100 · depois de 2 h sentado · medido pela pulseira'**
  String get diaryReference57OutOf100After2HSittingMeasuredByTheBand;

  /// No description provided for @diaryReferenceMomentOfCalm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Momento de calma'**
  String get diaryReferenceMomentOfCalm;

  /// No description provided for @diaryReference12MinLowStressMeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'12 min · estresse baixo · medido pela pulseira'**
  String get diaryReference12MinLowStressMeasuredByTheBand;

  /// No description provided for @diaryReferenceWalk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caminhada'**
  String get diaryReferenceWalk;

  /// No description provided for @diaryReference24Min21KmMeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'24 min · 2,1 km · medido pela pulseira'**
  String get diaryReference24Min21KmMeasuredByTheBand;

  /// No description provided for @diaryReferenceBodyReadyForSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corpo pronto para dormir'**
  String get diaryReferenceBodyReadyForSleep;

  /// No description provided for @diaryReference364CTemperatureDroppingMeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'36,4 °C · temperatura caindo · medido pela pulseira'**
  String get diaryReference364CTemperatureDroppingMeasuredByTheBand;

  /// No description provided for @diaryReference6H10OfSleepScore64MeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'6h10 de sono · nota 64 · medido pela pulseira'**
  String get diaryReference6H10OfSleepScore64MeasuredByTheBand;

  /// No description provided for @diaryReference42MinLoad61MeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'42 min · carga 61 · medido pela pulseira'**
  String get diaryReference42MinLoad61MeasuredByTheBand;

  /// No description provided for @diaryReferenceWentToBed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Foi dormir'**
  String get diaryReferenceWentToBed;

  /// No description provided for @diaryReference2240MeasuredByTheBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'22:40  · medido pela pulseira'**
  String get diaryReference2240MeasuredByTheBand;

  /// No description provided for @diaryAutomaticWokeUp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou'**
  String get diaryAutomaticWokeUp;

  /// No description provided for @diaryAutomaticActivity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atividade'**
  String get diaryAutomaticActivity;

  /// No description provided for @diaryChapterCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'de {count} capítulos'**
  String diaryChapterCount(int count);

  /// No description provided for @diaryDidNotHappenAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não aconteceu: {title}'**
  String diaryDidNotHappenAction(String title);

  /// No description provided for @diaryToggleAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcar {title}'**
  String diaryToggleAction(String title);

  /// No description provided for @diaryBandAndEntries.
  ///
  /// In pt_BR, this message translates to:
  /// **'{bandCount} da pulseira · {entryCount} registros seus'**
  String diaryBandAndEntries(int bandCount, int entryCount);

  /// No description provided for @diaryHowWasDate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como foi o dia {date}?'**
  String diaryHowWasDate(String date);

  /// No description provided for @diarySpeechLanguageUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'O reconhecimento de voz neste idioma não está disponível no aparelho. Você pode escrever.'**
  String get diarySpeechLanguageUnavailable;

  /// No description provided for @diaryWhatHappenedOnThisDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que aconteceu neste dia?'**
  String get diaryWhatHappenedOnThisDay;

  /// No description provided for @vitalityRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação'**
  String get vitalityRecovery;

  /// No description provided for @vitalityEnergy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Energia'**
  String get vitalityEnergy;

  /// No description provided for @vitalityMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem leitura'**
  String get vitalityMissing;

  /// No description provided for @vitalityLow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Baixa'**
  String get vitalityLow;

  /// No description provided for @vitalityGood.
  ///
  /// In pt_BR, this message translates to:
  /// **'Boa'**
  String get vitalityGood;

  /// No description provided for @vitalityGreat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ótima'**
  String get vitalityGreat;

  /// No description provided for @vitalityAttention.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atenção'**
  String get vitalityAttention;

  /// No description provided for @vitalityTodayRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação de hoje'**
  String get vitalityTodayRecovery;

  /// No description provided for @vitalityEnergyDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Energia ao longo do dia'**
  String get vitalityEnergyDay;

  /// No description provided for @vitalityForecastRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Previsão de recuperação'**
  String get vitalityForecastRecovery;

  /// No description provided for @vitalityForecastEnergy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Próximas horas'**
  String get vitalityForecastEnergy;

  /// No description provided for @vitalityYesterday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ontem'**
  String get vitalityYesterday;

  /// No description provided for @vitalityNormal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu normal'**
  String get vitalityNormal;

  /// No description provided for @vitalityAverage7.
  ///
  /// In pt_BR, this message translates to:
  /// **'Média 7 dias'**
  String get vitalityAverage7;

  /// No description provided for @vitalityAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'média'**
  String get vitalityAverage;

  /// No description provided for @vitalityToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'hoje'**
  String get vitalityToday;

  /// No description provided for @vitalityTomorrow.
  ///
  /// In pt_BR, this message translates to:
  /// **'amanhã'**
  String get vitalityTomorrow;

  /// No description provided for @vitalityNow.
  ///
  /// In pt_BR, this message translates to:
  /// **'agora'**
  String get vitalityNow;

  /// No description provided for @vitalityDetails.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver detalhes'**
  String get vitalityDetails;

  /// No description provided for @vitalitySettings.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ajustes'**
  String get vitalitySettings;

  /// No description provided for @vitalityRecoverySettings.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que a Recuperação considera e mostra para você.'**
  String get vitalityRecoverySettings;

  /// No description provided for @vitalityEnergySettings.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suas metas de movimento e os avisos da Energia.'**
  String get vitalityEnergySettings;

  /// No description provided for @vitalityCalculation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como calcular'**
  String get vitalityCalculation;

  /// No description provided for @vitalityTrainingSetting.
  ///
  /// In pt_BR, this message translates to:
  /// **'Considerar o treino de ontem'**
  String get vitalityTrainingSetting;

  /// No description provided for @vitalityTrainingHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga estimada a partir de duração e frequência de treinos registrados.'**
  String get vitalityTrainingHint;

  /// No description provided for @vitalityShowPage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar na página'**
  String get vitalityShowPage;

  /// No description provided for @vitalityFactors.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que pesou hoje'**
  String get vitalityFactors;

  /// No description provided for @vitalityFactorsHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'VFC, frequência, sono e carga'**
  String get vitalityFactorsHint;

  /// No description provided for @vitalityShowForecast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Previsão de amanhã'**
  String get vitalityShowForecast;

  /// No description provided for @vitalityShowWindows.
  ///
  /// In pt_BR, this message translates to:
  /// **'Janelas de energia'**
  String get vitalityShowWindows;

  /// No description provided for @vitalityWindowsHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Picos observados nas sincronizações do dia'**
  String get vitalityWindowsHint;

  /// No description provided for @vitalityNotices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos na página'**
  String get vitalityNotices;

  /// No description provided for @vitalityLowNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação baixa'**
  String get vitalityLowNotice;

  /// No description provided for @vitalityMorningNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Resumo da manhã'**
  String get vitalityMorningNotice;

  /// No description provided for @vitalityMovementNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hora de se mexer'**
  String get vitalityMovementNotice;

  /// No description provided for @vitalityGoalNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta alcançada'**
  String get vitalityGoalNotice;

  /// No description provided for @vitalityNoticeHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos exibidos ao abrir a página; não são notificações em segundo plano.'**
  String get vitalityNoticeHint;

  /// No description provided for @vitalityGoals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metas'**
  String get vitalityGoals;

  /// No description provided for @vitalityStepsGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de passos'**
  String get vitalityStepsGoal;

  /// No description provided for @vitalityActiveGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Minutos ativos'**
  String get vitalityActiveGoal;

  /// No description provided for @vitalityPerDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'por dia'**
  String get vitalityPerDay;

  /// No description provided for @vitalityData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados'**
  String get vitalityData;

  /// No description provided for @vitalityCalendar.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calendário'**
  String get vitalityCalendar;

  /// No description provided for @vitalityShare.
  ///
  /// In pt_BR, this message translates to:
  /// **'Compartilhar'**
  String get vitalityShare;

  /// No description provided for @vitalityExport.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exportar dados'**
  String get vitalityExport;

  /// No description provided for @vitalitySave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar'**
  String get vitalitySave;

  /// No description provided for @vitalitySaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Preferências salvas.'**
  String get vitalitySaved;

  /// No description provided for @vitalitySaveFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Suas alterações continuam aqui.'**
  String get vitalitySaveFailed;

  /// No description provided for @vitalityLoadingFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar. Tente novamente.'**
  String get vitalityLoadingFailed;

  /// No description provided for @vitalityRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get vitalityRetry;

  /// No description provided for @vitalityAccountChanged.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua conta mudou. Reabra esta página.'**
  String get vitalityAccountChanged;

  /// No description provided for @vitalityNoData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sincronize a pulseira para ver os sinais deste dia.'**
  String get vitalityNoData;

  /// No description provided for @vitalityNoBaseline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu normal aparece após 7 dias válidos nos 28 dias anteriores.'**
  String get vitalityNoBaseline;

  /// No description provided for @vitalityNoCurve.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há estimativas sincronizadas suficientes neste dia para uma curva.'**
  String get vitalityNoCurve;

  /// No description provided for @vitalityNoForecast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há histórico suficiente para uma previsão.'**
  String get vitalityNoForecast;

  /// No description provided for @vitalityEstimated.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estimativa baseada nos seus dados'**
  String get vitalityEstimated;

  /// No description provided for @vitalityEstimateExplanation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta nota é uma estimativa de bem-estar calculada a partir dos sinais disponíveis. Não é uma medição direta nem um diagnóstico.'**
  String get vitalityEstimateExplanation;

  /// No description provided for @vitalityForecastExplanation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cenário de evolução, não uma garantia. Novas leituras podem mudar a estimativa.'**
  String get vitalityForecastExplanation;

  /// No description provided for @vitalityCurveExplanation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pontos registrados em sincronizações reais. Intervalos sem leituras ficam em branco.'**
  String get vitalityCurveExplanation;

  /// No description provided for @vitalityDemo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Demonstração · dados de referência'**
  String get vitalityDemo;

  /// No description provided for @vitalityRecoveryReady.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu corpo está pronto para um dia forte.'**
  String get vitalityRecoveryReady;

  /// No description provided for @vitalityRecoveryLow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu corpo ainda está se recuperando. Hoje é dia de pegar leve.'**
  String get vitalityRecoveryLow;

  /// No description provided for @vitalityRecoveryRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu corpo pede descanso hoje.'**
  String get vitalityRecoveryRest;

  /// No description provided for @vitalityEnergyReady.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bom pico pela manhã. Agora, poupe o corpo.'**
  String get vitalityEnergyReady;

  /// No description provided for @vitalityEnergyLow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Energia mais baixa hoje. Faça o importante cedo.'**
  String get vitalityEnergyLow;

  /// No description provided for @vitalityEnergyRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pouca energia hoje. Priorize o descanso.'**
  String get vitalityEnergyRest;

  /// No description provided for @vitalityRecoveryAnalysis.
  ///
  /// In pt_BR, this message translates to:
  /// **'A VFC, o estresse e os treinos registrados ajudam a compor esta estimativa. Compare os sinais abaixo e acompanhe a tendência, sem tirar conclusões a partir de um dia isolado.'**
  String get vitalityRecoveryAnalysis;

  /// No description provided for @vitalityEnergyAnalysis.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sono verificado, estresse, VFC e passos contribuem para esta estimativa. A curva mostra apenas os pontos capturados durante as sincronizações.'**
  String get vitalityEnergyAnalysis;

  /// No description provided for @vitalityMetrics.
  ///
  /// In pt_BR, this message translates to:
  /// **'Principais métricas'**
  String get vitalityMetrics;

  /// No description provided for @vitalityRecoveryMetrics.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que a recuperação de hoje quer dizer para o seu dia.'**
  String get vitalityRecoveryMetrics;

  /// No description provided for @vitalityEnergyMetrics.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que mexe com a sua energia hoje.'**
  String get vitalityEnergyMetrics;

  /// No description provided for @vitalityTraining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga de treino'**
  String get vitalityTraining;

  /// No description provided for @vitalityStress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Estresse'**
  String get vitalityStress;

  /// No description provided for @vitalityHRV.
  ///
  /// In pt_BR, this message translates to:
  /// **'VFC'**
  String get vitalityHRV;

  /// No description provided for @vitalityRHR.
  ///
  /// In pt_BR, this message translates to:
  /// **'FC em repouso'**
  String get vitalityRHR;

  /// No description provided for @vitalityVO2.
  ///
  /// In pt_BR, this message translates to:
  /// **'VO₂ Max'**
  String get vitalityVO2;

  /// No description provided for @vitalitySleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sono'**
  String get vitalitySleep;

  /// No description provided for @vitalityTemperature.
  ///
  /// In pt_BR, this message translates to:
  /// **'Temperatura'**
  String get vitalityTemperature;

  /// No description provided for @vitalityBreathing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Respiração'**
  String get vitalityBreathing;

  /// No description provided for @vitalitySteps.
  ///
  /// In pt_BR, this message translates to:
  /// **'Passos'**
  String get vitalitySteps;

  /// No description provided for @vitalityActiveMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'Min. ativos'**
  String get vitalityActiveMinutes;

  /// No description provided for @vitalityCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calorias'**
  String get vitalityCalories;

  /// No description provided for @vitalitySignals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinais desta leitura'**
  String get vitalitySignals;

  /// No description provided for @vitalityRecoveryWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação nos últimos 7 dias'**
  String get vitalityRecoveryWeek;

  /// No description provided for @vitalityEnergyWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Energia nos últimos 7 dias'**
  String get vitalityEnergyWeek;

  /// No description provided for @vitalityWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semana'**
  String get vitalityWeek;

  /// No description provided for @vitalityMonth.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mês'**
  String get vitalityMonth;

  /// No description provided for @vitalityDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia'**
  String get vitalityDay;

  /// No description provided for @vitalityMetricDetails.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sobre esta leitura'**
  String get vitalityMetricDetails;

  /// No description provided for @vitalityMissingMetric.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este sinal não foi medido ou sincronizado neste dia.'**
  String get vitalityMissingMetric;

  /// No description provided for @vitalityWeekExplanation.
  ///
  /// In pt_BR, this message translates to:
  /// **'As médias usam apenas os dias com dados. Dias sem leitura não entram como zero.'**
  String get vitalityWeekExplanation;

  /// No description provided for @vitalityDiary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu Diário'**
  String get vitalityDiary;

  /// No description provided for @vitalityDiaryHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Um toque em cada. Vai direto para o seu Diário e ajuda o Atlas a entender o seu dia.'**
  String get vitalityDiaryHint;

  /// No description provided for @vitalityWakeQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como você acordou?'**
  String get vitalityWakeQuestion;

  /// No description provided for @vitalityEnergyQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como está sua disposição?'**
  String get vitalityEnergyQuestion;

  /// No description provided for @vitalitySoreness.
  ///
  /// In pt_BR, this message translates to:
  /// **'Está com dor muscular?'**
  String get vitalitySoreness;

  /// No description provided for @vitalityFlu.
  ///
  /// In pt_BR, this message translates to:
  /// **'Algum sinal de gripe?'**
  String get vitalityFlu;

  /// No description provided for @vitalityBreakfast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tomou café da manhã?'**
  String get vitalityBreakfast;

  /// No description provided for @vitalityNap.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cochilou hoje?'**
  String get vitalityNap;

  /// No description provided for @vitalityScaleBad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito mal'**
  String get vitalityScaleBad;

  /// No description provided for @vitalityScaleGood.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito bem'**
  String get vitalityScaleGood;

  /// No description provided for @vitalityScaleLow.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito baixa'**
  String get vitalityScaleLow;

  /// No description provided for @vitalityScaleHigh.
  ///
  /// In pt_BR, this message translates to:
  /// **'Muito boa'**
  String get vitalityScaleHigh;

  /// No description provided for @vitalityMore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar mais'**
  String get vitalityMore;

  /// No description provided for @vitalityLess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar menos'**
  String get vitalityLess;

  /// No description provided for @vitalityAskAtlas.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conversar com Atlas'**
  String get vitalityAskAtlas;

  /// No description provided for @vitalityShareFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível compartilhar ou exportar. Tente novamente.'**
  String get vitalityShareFailed;

  /// No description provided for @vitalityPremium.
  ///
  /// In pt_BR, this message translates to:
  /// **'O histórico de 30 dias requer Premium.'**
  String get vitalityPremium;

  /// No description provided for @vitalityGoalReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você alcançou sua meta de passos neste dia.'**
  String get vitalityGoalReached;

  /// No description provided for @vitalityMovementHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Veja seus minutos ativos e encontre uma pausa para se movimentar.'**
  String get vitalityMovementHint;

  /// No description provided for @vitalityOpenDiary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrir Diário'**
  String get vitalityOpenDiary;

  /// No description provided for @vitalitySyncTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Última sincronização'**
  String get vitalitySyncTime;

  /// No description provided for @vitalityInfo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Como funciona'**
  String get vitalityInfo;

  /// No description provided for @vitalityScoreSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'{score} de 100 · {status}'**
  String vitalityScoreSummary(String score, String status);

  /// No description provided for @vitalityComparedWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'{delta} sobre a semana anterior'**
  String vitalityComparedWeek(String delta);

  /// No description provided for @vitalityPeakAt.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pico observado: {score} às {time}'**
  String vitalityPeakAt(String score, String time);

  /// No description provided for @vitalitySelectedPoint.
  ///
  /// In pt_BR, this message translates to:
  /// **'{date} · {score}'**
  String vitalitySelectedPoint(String date, String score);

  /// No description provided for @vitalityEnergyPeakForecast.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pico de {peak} às {peakTime} · previsão de {forecast} às {forecastTime}'**
  String vitalityEnergyPeakForecast(
    String peak,
    String peakTime,
    String forecast,
    String forecastTime,
  );

  /// No description provided for @vitalityRecoveryWeekUp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua recuperação subiu nesta semana.'**
  String get vitalityRecoveryWeekUp;

  /// No description provided for @vitalityRecoveryWeekDown.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua recuperação caiu um pouco nesta semana.'**
  String get vitalityRecoveryWeekDown;

  /// No description provided for @vitalityEnergyWeekUp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua energia subiu nesta semana.'**
  String get vitalityEnergyWeekUp;

  /// No description provided for @vitalityEnergyWeekDown.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua energia caiu um pouco nesta semana.'**
  String get vitalityEnergyWeekDown;

  /// No description provided for @vitalityWeekSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'A média dos últimos 7 dias foi {average}, {delta} sobre a semana anterior.'**
  String vitalityWeekSummary(String average, String delta);

  /// No description provided for @communityMyTeams.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus times'**
  String get communityMyTeams;

  /// No description provided for @communityMyChallenges.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus desafios'**
  String get communityMyChallenges;

  /// No description provided for @communityInvites.
  ///
  /// In pt_BR, this message translates to:
  /// **'Convites'**
  String get communityInvites;

  /// No description provided for @communityInviteOne.
  ///
  /// In pt_BR, this message translates to:
  /// **'Convite'**
  String get communityInviteOne;

  /// No description provided for @communityInviteTeam.
  ///
  /// In pt_BR, this message translates to:
  /// **'Time'**
  String get communityInviteTeam;

  /// No description provided for @communityInviteChallenge.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desafio'**
  String get communityInviteChallenge;

  /// No description provided for @communityInviteNone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum convite agora.'**
  String get communityInviteNone;

  /// No description provided for @communityMissedToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não contou'**
  String get communityMissedToday;

  /// No description provided for @communityPendingToday.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falta hoje'**
  String get communityPendingToday;

  /// No description provided for @communityNotStarted.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não começou'**
  String get communityNotStarted;

  /// No description provided for @communityConcluded.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desafios concluídos'**
  String get communityConcluded;

  /// No description provided for @communityConcludedSub.
  ///
  /// In pt_BR, this message translates to:
  /// **'os resultados dos que você terminou'**
  String get communityConcludedSub;

  /// No description provided for @communityConcludedEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os desafios que você terminar aparecem aqui.'**
  String get communityConcludedEmpty;

  /// No description provided for @communityJoinWithCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar com código'**
  String get communityJoinWithCode;

  /// No description provided for @communityCreateTeam.
  ///
  /// In pt_BR, this message translates to:
  /// **'Criar time'**
  String get communityCreateTeam;

  /// No description provided for @communityTeamsEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Crie um time com quem você quiser, ou entre com o código que te mandaram.'**
  String get communityTeamsEmpty;

  /// No description provided for @communityChallengesEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os desafios chegam por convite da BYND e dos médicos parceiros. Qualquer pessoa pode entrar, com ou sem time.'**
  String get communityChallengesEmpty;

  /// No description provided for @communityMarkDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcar como feito'**
  String get communityMarkDay;

  /// No description provided for @communityDurationDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'{days} dias'**
  String communityDurationDays(int days);

  /// No description provided for @communityStartsOn.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começa {date}'**
  String communityStartsOn(String date);

  /// No description provided for @activityGpsLocating.
  ///
  /// In pt_BR, this message translates to:
  /// **'Localizando GPS…'**
  String get activityGpsLocating;

  /// No description provided for @activityGpsReady.
  ///
  /// In pt_BR, this message translates to:
  /// **'GPS pronto'**
  String get activityGpsReady;

  /// No description provided for @activityGpsDisabled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ative os serviços de localização'**
  String get activityGpsDisabled;

  /// No description provided for @activityGpsDenied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Permissão de localização negada'**
  String get activityGpsDenied;

  /// No description provided for @activityGpsDeniedForever.
  ///
  /// In pt_BR, this message translates to:
  /// **'Permita a localização nos ajustes'**
  String get activityGpsDeniedForever;

  /// No description provided for @activityGpsError.
  ///
  /// In pt_BR, this message translates to:
  /// **'GPS indisponível'**
  String get activityGpsError;

  /// No description provided for @activityBandDisconnected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira desconectada'**
  String get activityBandDisconnected;

  /// No description provided for @activityBandBattery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Bateria da pulseira'**
  String get activityBandBattery;

  /// No description provided for @activityHeartUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca indisponível'**
  String get activityHeartUnavailable;

  /// No description provided for @activitySessionLocal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sessão local · não salva'**
  String get activitySessionLocal;

  /// No description provided for @activityDistance.
  ///
  /// In pt_BR, this message translates to:
  /// **'Distância'**
  String get activityDistance;

  /// No description provided for @activityPause.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausar'**
  String get activityPause;

  /// No description provided for @activityResume.
  ///
  /// In pt_BR, this message translates to:
  /// **'Continuar'**
  String get activityResume;

  /// No description provided for @activityFinish.
  ///
  /// In pt_BR, this message translates to:
  /// **'Finalizar'**
  String get activityFinish;

  /// No description provided for @activityEndTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encerrar o treino?'**
  String get activityEndTitle;

  /// No description provided for @activityDiscardAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descartar'**
  String get activityDiscardAction;

  /// No description provided for @activitySaveWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar treino'**
  String get activitySaveWorkout;

  /// No description provided for @activitySavedAnalysisUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados insuficientes para comparar este treino.'**
  String get activitySavedAnalysisUnavailable;

  /// No description provided for @activitySavedComparisonTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Comparado com o treino anterior'**
  String get activitySavedComparisonTitle;

  /// No description provided for @activitySavedThisWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este treino'**
  String get activitySavedThisWorkout;

  /// No description provided for @activitySavedPreviousWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino anterior'**
  String get activitySavedPreviousWorkout;

  /// No description provided for @liveLoadAfterSave.
  ///
  /// In pt_BR, this message translates to:
  /// **'A carga desta sessão é calculada depois de salvar.'**
  String get liveLoadAfterSave;

  /// No description provided for @activitySavedZonesUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Zonas de frequência cardíaca indisponíveis'**
  String get activitySavedZonesUnavailable;

  /// No description provided for @activitySavedTraining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino realizado'**
  String get activitySavedTraining;

  /// No description provided for @activitySavedHalves.
  ///
  /// In pt_BR, this message translates to:
  /// **'As duas metades'**
  String get activitySavedHalves;

  /// No description provided for @activitySavedFirstHalf.
  ///
  /// In pt_BR, this message translates to:
  /// **'1a metade'**
  String get activitySavedFirstHalf;

  /// No description provided for @activitySavedSecondHalf.
  ///
  /// In pt_BR, this message translates to:
  /// **'2a metade'**
  String get activitySavedSecondHalf;

  /// No description provided for @activitySavedRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recuperação'**
  String get activitySavedRecovery;

  /// No description provided for @activitySavedRecoveryUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados de recuperação indisponíveis'**
  String get activitySavedRecoveryUnavailable;

  /// No description provided for @activitySavedRecent.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus últimos treinos'**
  String get activitySavedRecent;

  /// No description provided for @activitySavedRecentEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum treino deste tipo salvo ainda.'**
  String get activitySavedRecentEmpty;

  /// No description provided for @activitySavedRecentError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar os treinos salvos.'**
  String get activitySavedRecentError;

  /// No description provided for @activitySavedRoute.
  ///
  /// In pt_BR, this message translates to:
  /// **'Percurso'**
  String get activitySavedRoute;

  /// No description provided for @activitySavedSplits.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parciais'**
  String get activitySavedSplits;

  /// No description provided for @activitySavedElevation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Elevação'**
  String get activitySavedElevation;

  /// No description provided for @activitySavedAveragePace.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ritmo médio'**
  String get activitySavedAveragePace;

  /// No description provided for @activitySavedElevationGain.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ganho de elevação'**
  String get activitySavedElevationGain;

  /// No description provided for @workoutLoadTrendTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga dos treinos'**
  String get workoutLoadTrendTitle;

  /// No description provided for @workoutLoadTrendMethod.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esforço × minutos ativos'**
  String get workoutLoadTrendMethod;

  /// No description provided for @workoutLoadTrendNormal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua faixa habitual'**
  String get workoutLoadTrendNormal;

  /// No description provided for @workoutLoadTrendBaselineBuilding.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua faixa pessoal aparece após 14 dias confiáveis.'**
  String get workoutLoadTrendBaselineBuilding;

  /// No description provided for @workoutLoadTrendMoreRatedDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avalie pelo menos 7 dias de treino no período-base para formar sua faixa pessoal.'**
  String get workoutLoadTrendMoreRatedDays;

  /// No description provided for @workoutLoadTrendUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tendência de carga indisponível.'**
  String get workoutLoadTrendUnavailable;

  /// No description provided for @workoutLoadTrendUnscored.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treinos sem avaliação de esforço não entram no cálculo.'**
  String get workoutLoadTrendUnscored;

  /// No description provided for @activitySavedCadence.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cadência'**
  String get activitySavedCadence;

  /// No description provided for @activitySavedRouteUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Percurso indisponível'**
  String get activitySavedRouteUnavailable;

  /// No description provided for @activitySavedSplitsUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parciais indisponíveis'**
  String get activitySavedSplitsUnavailable;

  /// No description provided for @activitySavedElevationUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados de elevação indisponíveis'**
  String get activitySavedElevationUnavailable;

  /// No description provided for @activitySplitSpeed.
  ///
  /// In pt_BR, this message translates to:
  /// **'velocidade por km'**
  String get activitySplitSpeed;

  /// No description provided for @activitySplitPace.
  ///
  /// In pt_BR, this message translates to:
  /// **'ritmo por km'**
  String get activitySplitPace;

  /// No description provided for @activitySplitKm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Km {number}'**
  String activitySplitKm(String number);

  /// No description provided for @activitySplitUntil.
  ///
  /// In pt_BR, this message translates to:
  /// **'Até {distance} km'**
  String activitySplitUntil(String distance);

  /// No description provided for @activitySplitBest.
  ///
  /// In pt_BR, this message translates to:
  /// **'melhor'**
  String get activitySplitBest;

  /// No description provided for @activityDurationHours.
  ///
  /// In pt_BR, this message translates to:
  /// **'{hours} h {minutes} min'**
  String activityDurationHours(String hours, String minutes);

  /// No description provided for @activityDurationMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'{minutes} min'**
  String activityDurationMinutes(String minutes);

  /// No description provided for @activityDurationSeconds.
  ///
  /// In pt_BR, this message translates to:
  /// **'{seconds} s'**
  String activityDurationSeconds(String seconds);

  /// No description provided for @activityShareRemoveBackground.
  ///
  /// In pt_BR, this message translates to:
  /// **'Remover o fundo da imagem'**
  String get activityShareRemoveBackground;

  /// No description provided for @activityShareRemoveDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'para colocar por cima de uma foto sua'**
  String get activityShareRemoveDescription;

  /// No description provided for @activityShareVia.
  ///
  /// In pt_BR, this message translates to:
  /// **'COMPARTILHAR POR'**
  String get activityShareVia;

  /// No description provided for @activityShareSave.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar'**
  String get activityShareSave;

  /// No description provided for @activityShareOther.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outros'**
  String get activityShareOther;

  /// No description provided for @activityShareCopyImage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Copiar imagem'**
  String get activityShareCopyImage;

  /// No description provided for @activityShareMoreApps.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mais apps'**
  String get activityShareMoreApps;

  /// No description provided for @activityShareFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível compartilhar a imagem.'**
  String get activityShareFailed;

  /// No description provided for @activityShareUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ação indisponível neste dispositivo.'**
  String get activityShareUnavailable;

  /// No description provided for @activityShareDemo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dados de exemplo'**
  String get activityShareDemo;

  /// No description provided for @activityShareImageFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível gerar a imagem.'**
  String get activityShareImageFailed;

  /// No description provided for @activityShareSaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'Imagem salva no dispositivo.'**
  String get activityShareSaved;

  /// No description provided for @activityShareCopied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Imagem copiada.'**
  String get activityShareCopied;

  /// No description provided for @activityShareTargetMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aplicativo não encontrado ou não aceita imagens.'**
  String get activityShareTargetMissing;

  /// No description provided for @activityShareSaveFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar a imagem.'**
  String get activityShareSaveFailed;

  /// No description provided for @activityShareCopyFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível copiar a imagem.'**
  String get activityShareCopyFailed;

  /// No description provided for @activitySharePermissionDenied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Permissão negada. Autorize o acesso às fotos nas configurações.'**
  String get activitySharePermissionDenied;

  /// No description provided for @activitySavedLocal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino salvo neste dispositivo'**
  String get activitySavedLocal;

  /// No description provided for @activitySaveError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível salvar. Tente novamente.'**
  String get activitySaveError;

  /// No description provided for @activitySaveUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar ainda não está disponível; esta sessão não foi salva.'**
  String get activitySaveUnavailable;

  /// No description provided for @activityDiscardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encerrar a sessão?'**
  String get activityDiscardTitle;

  /// No description provided for @activityEndMetricTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo'**
  String get activityEndMetricTime;

  /// No description provided for @activityEndMetricLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga'**
  String get activityEndMetricLoad;

  /// No description provided for @activityEndHeartRateUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca indisponível'**
  String get activityEndHeartRateUnavailable;

  /// No description provided for @activityEndZoneUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Zona cardíaca indisponível'**
  String get activityEndZoneUnavailable;

  /// No description provided for @activityDiscardMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'A sessão e o percurso serão descartados.'**
  String get activityDiscardMessage;

  /// No description provided for @activityInProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino em andamento'**
  String get activityInProgress;

  /// No description provided for @activityFinishAndStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encerrar e começar'**
  String get activityFinishAndStart;

  /// No description provided for @activityRecoverTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Retomar o treino?'**
  String get activityRecoverTitle;

  /// No description provided for @activityRecoverMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'O treino será reaberto em pausa, a partir do último progresso salvo.'**
  String get activityRecoverMessage;

  /// No description provided for @activityRecoverDiscardTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descartar este treino?'**
  String get activityRecoverDiscardTitle;

  /// No description provided for @activityRecoverDiscardWarning.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu progresso salvo será apagado. Esta ação não pode ser desfeita.'**
  String get activityRecoverDiscardWarning;

  /// No description provided for @activityRecoverContinue.
  ///
  /// In pt_BR, this message translates to:
  /// **'Retomar'**
  String get activityRecoverContinue;

  /// No description provided for @activityRecoverDiscard.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descartar'**
  String get activityRecoverDiscard;

  /// No description provided for @activityRecoveryError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível restaurar o treino. O progresso salvo continua neste dispositivo.'**
  String get activityRecoveryError;

  /// No description provided for @activityCountdownGo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vai!'**
  String get activityCountdownGo;

  /// No description provided for @activityCancel.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cancelar'**
  String get activityCancel;

  /// No description provided for @activityConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Finalizar'**
  String get activityConfirm;

  /// No description provided for @activityGpsTimedOut.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo de localização esgotado'**
  String get activityGpsTimedOut;

  /// No description provided for @activityGpsLowAccuracy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Baixa precisão do GPS'**
  String get activityGpsLowAccuracy;

  /// No description provided for @activityGpsSignalLost.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinal de GPS perdido'**
  String get activityGpsSignalLost;

  /// No description provided for @activityGpsAccuracy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Precisão da localização: cerca de {meters} m'**
  String activityGpsAccuracy(int meters);

  /// No description provided for @activityRecenter.
  ///
  /// In pt_BR, this message translates to:
  /// **'Centralizar mapa'**
  String get activityRecenter;

  /// No description provided for @activityRetryGps.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get activityRetryGps;

  /// No description provided for @activityPausedInBackground.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausado em segundo plano · toque em Continuar'**
  String get activityPausedInBackground;

  /// No description provided for @activityDemoLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga de demonstração'**
  String get activityDemoLoad;

  /// No description provided for @liveHeart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca'**
  String get liveHeart;

  /// No description provided for @liveLoadShort.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga'**
  String get liveLoadShort;

  /// No description provided for @liveLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga da atividade'**
  String get liveLoad;

  /// No description provided for @liveMap.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mapa'**
  String get liveMap;

  /// No description provided for @liveViewExercises.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver exercícios'**
  String get liveViewExercises;

  /// No description provided for @liveDayLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga do dia'**
  String get liveDayLoad;

  /// No description provided for @liveDayTarget.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dia contra o alvo'**
  String get liveDayTarget;

  /// No description provided for @liveFreeWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'TREINO LIVRE'**
  String get liveFreeWorkout;

  /// No description provided for @liveFreeQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Qual exercício agora?'**
  String get liveFreeQuestion;

  /// No description provided for @liveFreeHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha o exercício e marque as séries conforme fizer.'**
  String get liveFreeHint;

  /// No description provided for @liveStrengthSets.
  ///
  /// In pt_BR, this message translates to:
  /// **'Séries'**
  String get liveStrengthSets;

  /// No description provided for @liveCompleteSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'Concluir série'**
  String get liveCompleteSet;

  /// No description provided for @liveStrengthProgress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exercício {current} de {total}'**
  String liveStrengthProgress(int current, int total);

  /// No description provided for @liveStrengthSaveQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Salvar o treino?'**
  String get liveStrengthSaveQuestion;

  /// No description provided for @liveStrengthComplete.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino concluído'**
  String get liveStrengthComplete;

  /// No description provided for @liveStrengthNext.
  ///
  /// In pt_BR, this message translates to:
  /// **'Próximo'**
  String get liveStrengthNext;

  /// No description provided for @liveStrengthNoNext.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sem mais exercícios'**
  String get liveStrengthNoNext;

  /// No description provided for @liveOverview.
  ///
  /// In pt_BR, this message translates to:
  /// **'Visão geral'**
  String get liveOverview;

  /// No description provided for @liveRounds.
  ///
  /// In pt_BR, this message translates to:
  /// **'Rounds'**
  String get liveRounds;

  /// No description provided for @liveNow.
  ///
  /// In pt_BR, this message translates to:
  /// **'AO VIVO'**
  String get liveNow;

  /// No description provided for @livePaused.
  ///
  /// In pt_BR, this message translates to:
  /// **'PAUSA'**
  String get livePaused;

  /// No description provided for @liveAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'MÉDIA'**
  String get liveAverage;

  /// No description provided for @liveMaximum.
  ///
  /// In pt_BR, this message translates to:
  /// **'MÁXIMA'**
  String get liveMaximum;

  /// No description provided for @liveCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calorias'**
  String get liveCalories;

  /// No description provided for @liveTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo'**
  String get liveTime;

  /// No description provided for @livePace.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ritmo'**
  String get livePace;

  /// No description provided for @liveUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Indisponível'**
  String get liveUnavailable;

  /// No description provided for @liveNoSensor.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca indisponível'**
  String get liveNoSensor;

  /// No description provided for @liveNoLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga da atividade indisponível'**
  String get liveNoLoad;

  /// No description provided for @liveTenMinutesAgo.
  ///
  /// In pt_BR, this message translates to:
  /// **'−10 min'**
  String get liveTenMinutesAgo;

  /// No description provided for @liveChartNow.
  ///
  /// In pt_BR, this message translates to:
  /// **'agora'**
  String get liveChartNow;

  /// No description provided for @liveWithWorkout.
  ///
  /// In pt_BR, this message translates to:
  /// **'com este treino'**
  String get liveWithWorkout;

  /// No description provided for @liveTargetUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alvo indisponível'**
  String get liveTargetUnavailable;

  /// No description provided for @liveWorkoutDuration.
  ///
  /// In pt_BR, this message translates to:
  /// **'de treino'**
  String get liveWorkoutDuration;

  /// No description provided for @liveNoChart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Histórico cardíaco indisponível'**
  String get liveNoChart;

  /// No description provided for @liveEnd.
  ///
  /// In pt_BR, this message translates to:
  /// **'Encerrar'**
  String get liveEnd;

  /// No description provided for @liveRound.
  ///
  /// In pt_BR, this message translates to:
  /// **'Round'**
  String get liveRound;

  /// No description provided for @liveRoundOf.
  ///
  /// In pt_BR, this message translates to:
  /// **'Round {current} de {total}'**
  String liveRoundOf(int current, int total);

  /// No description provided for @liveRestNextSet.
  ///
  /// In pt_BR, this message translates to:
  /// **'série {current} de {total}'**
  String liveRestNextSet(int current, int total);

  /// No description provided for @liveSkipRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pular descanso'**
  String get liveSkipRest;

  /// No description provided for @liveRestCompleted.
  ///
  /// In pt_BR, this message translates to:
  /// **'série {current} de {total} feita'**
  String liveRestCompleted(int current, int total);

  /// No description provided for @liveRest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Descanso'**
  String get liveRest;

  /// No description provided for @liveRoundDemo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Demonstração · os tempos são ilustrativos'**
  String get liveRoundDemo;

  /// No description provided for @liveRemaining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falta'**
  String get liveRemaining;

  /// No description provided for @liveGame.
  ///
  /// In pt_BR, this message translates to:
  /// **'Jogo'**
  String get liveGame;

  /// No description provided for @liveMatchTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo de jogo'**
  String get liveMatchTime;

  /// No description provided for @liveMatchInPlay.
  ///
  /// In pt_BR, this message translates to:
  /// **'em jogo'**
  String get liveMatchInPlay;

  /// No description provided for @liveMatchSegmentOf.
  ///
  /// In pt_BR, this message translates to:
  /// **'{label} de {total}'**
  String liveMatchSegmentOf(String label, int total);

  /// No description provided for @liveMatchSegmentLength.
  ///
  /// In pt_BR, this message translates to:
  /// **'{unit} de ~{minutes} min'**
  String liveMatchSegmentLength(String unit, int minutes);

  /// No description provided for @liveMatchNextBlock.
  ///
  /// In pt_BR, this message translates to:
  /// **'próximos 10 min em {time}'**
  String liveMatchNextBlock(String time);

  /// No description provided for @liveMatchSegmentTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'{index, select, 1{Primeiro {unit}} 2{Segundo {unit}} 3{Terceiro {unit}} 4{Quarto {unit}} 5{Quinto {unit}} other{{index}º {unit}}}'**
  String liveMatchSegmentTitle(String index, String unit);

  /// No description provided for @liveMatchUnitsHalf.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, =1{tempo} other{tempos}}'**
  String liveMatchUnitsHalf(int count);

  /// No description provided for @liveMatchUnitsQuarter.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, =1{quarto} other{quartos}}'**
  String liveMatchUnitsQuarter(int count);

  /// No description provided for @liveMatchUnitsPeriod.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, =1{período} other{períodos}}'**
  String liveMatchUnitsPeriod(int count);

  /// No description provided for @liveMatchUnitsChukker.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, =1{chukker} other{chukkers}}'**
  String liveMatchUnitsChukker(int count);

  /// No description provided for @liveExerciseUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro dos exercícios ainda indisponível'**
  String get liveExerciseUnavailable;

  /// No description provided for @liveLocalOnly.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sessão local · não salva'**
  String get liveLocalOnly;

  /// No description provided for @liveZoneDuration.
  ///
  /// In pt_BR, this message translates to:
  /// **'Há {seconds} s na zona {zone}'**
  String liveZoneDuration(int seconds, int zone);

  /// No description provided for @liveBelowGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'ABAIXO DO ALVO'**
  String get liveBelowGoal;

  /// No description provided for @liveAboveGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'ACIMA DO ALVO'**
  String get liveAboveGoal;

  /// No description provided for @liveInGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'NO ALVO'**
  String get liveInGoal;

  /// No description provided for @liveEstimate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carga estimada'**
  String get liveEstimate;

  /// No description provided for @liveGoalReached.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta alcançada'**
  String get liveGoalReached;

  /// No description provided for @liveRemainingLoad.
  ///
  /// In pt_BR, this message translates to:
  /// **'faltam {points}'**
  String liveRemainingLoad(int points);

  /// No description provided for @liveOfGoal.
  ///
  /// In pt_BR, this message translates to:
  /// **'de {points}'**
  String liveOfGoal(int points);

  /// No description provided for @liveZone.
  ///
  /// In pt_BR, this message translates to:
  /// **'ZONA'**
  String get liveZone;

  /// No description provided for @liveMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'min'**
  String get liveMinutes;

  /// No description provided for @liveGpsRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar GPS novamente'**
  String get liveGpsRetry;

  /// No description provided for @activityMapLoadFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'O mapa não carregou por completo. Verifique sua conexão.'**
  String get activityMapLoadFailed;

  /// No description provided for @activityRetryMap.
  ///
  /// In pt_BR, this message translates to:
  /// **'Recarregar mapa'**
  String get activityRetryMap;

  /// No description provided for @readingTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Leituras'**
  String get readingTitle;

  /// No description provided for @readingViewAll.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ver todos'**
  String get readingViewAll;

  /// No description provided for @readingAll.
  ///
  /// In pt_BR, this message translates to:
  /// **'Todos'**
  String get readingAll;

  /// No description provided for @readingSearch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar entre {count} leituras'**
  String readingSearch(int count);

  /// No description provided for @readingClearSearch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Limpar busca'**
  String get readingClearSearch;

  /// No description provided for @readingEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nada encontrado. Tente “sono” ou “corrida”.'**
  String get readingEmpty;

  /// No description provided for @readingDurationUnit.
  ///
  /// In pt_BR, this message translates to:
  /// **'min de leitura'**
  String get readingDurationUnit;

  /// No description provided for @readingRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar carregar leituras novamente'**
  String get readingRetry;

  /// No description provided for @readingMetricActive.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus minutos ativos'**
  String get readingMetricActive;

  /// No description provided for @readingMetricRecovery.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua recuperação'**
  String get readingMetricRecovery;

  /// No description provided for @readingMetricHrv.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua VFC'**
  String get readingMetricHrv;

  /// No description provided for @readingMetricDeepSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu sono profundo'**
  String get readingMetricDeepSleep;

  /// No description provided for @readingMetricRegularity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua regularidade'**
  String get readingMetricRegularity;

  /// No description provided for @readingMetricRestingHr.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua FC de repouso'**
  String get readingMetricRestingHr;

  /// No description provided for @readingMetricStress.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu estresse médio'**
  String get readingMetricStress;

  /// No description provided for @readingMetricWorkouts.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus treinos'**
  String get readingMetricWorkouts;

  /// No description provided for @readingMinutesPerDay.
  ///
  /// In pt_BR, this message translates to:
  /// **'min por dia'**
  String get readingMinutesPerDay;

  /// No description provided for @readingOutOfHundred.
  ///
  /// In pt_BR, this message translates to:
  /// **'de 100'**
  String get readingOutOfHundred;

  /// No description provided for @readingPerNight.
  ///
  /// In pt_BR, this message translates to:
  /// **'por noite'**
  String get readingPerNight;

  /// No description provided for @readingSavedOnDevice.
  ///
  /// In pt_BR, this message translates to:
  /// **'salvos neste dispositivo'**
  String get readingSavedOnDevice;

  /// No description provided for @readingLastSevenDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'{name} · últimos 7 dias'**
  String readingLastSevenDays(String name);

  /// No description provided for @readingThirtyDayAverage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Média dos últimos 30 dias: {value}.'**
  String readingThirtyDayAverage(String value);

  /// No description provided for @readingMeasuredDays.
  ///
  /// In pt_BR, this message translates to:
  /// **'{count, plural, one{1 dia com dados} other{{count} dias com dados}}'**
  String readingMeasuredDays(int count);

  /// No description provided for @readingMetricLoading.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregando seus dados…'**
  String get readingMetricLoading;

  /// No description provided for @readingMetricUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum dado disponível neste período.'**
  String get readingMetricUnavailable;

  /// No description provided for @workoutHistoryEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum treino foi registrado neste período.'**
  String get workoutHistoryEmpty;

  /// No description provided for @workoutHistoryNoTraining.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum treino registrado hoje. Atividades de recuperação e cotidianas ainda aparecem abaixo.'**
  String get workoutHistoryNoTraining;

  /// No description provided for @workoutHistoryLoadError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível carregar os treinos. Tente novamente.'**
  String get workoutHistoryLoadError;

  /// No description provided for @workoutHistoryRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tentar novamente'**
  String get workoutHistoryRetry;

  /// No description provided for @workoutHistoryLoadMore.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregar mais'**
  String get workoutHistoryLoadMore;

  /// No description provided for @workoutHistorySessions.
  ///
  /// In pt_BR, this message translates to:
  /// **'treinos'**
  String get workoutHistorySessions;

  /// No description provided for @workoutHistoryTotalActiveMinutes.
  ///
  /// In pt_BR, this message translates to:
  /// **'{minutes} minutos ativos'**
  String workoutHistoryTotalActiveMinutes(int minutes);

  /// No description provided for @workoutHistoryPending.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aguardando sincronização'**
  String get workoutHistoryPending;

  /// No description provided for @workoutHistoryUploadFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Falha na sincronização'**
  String get workoutHistoryUploadFailed;

  /// No description provided for @workoutHistoryActiveTime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tempo ativo'**
  String get workoutHistoryActiveTime;

  /// No description provided for @workoutHistoryHeartRate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Frequência cardíaca média'**
  String get workoutHistoryHeartRate;

  /// No description provided for @workoutHistoryDistance.
  ///
  /// In pt_BR, this message translates to:
  /// **'Distância'**
  String get workoutHistoryDistance;

  /// No description provided for @settingsBand.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira'**
  String get settingsBand;

  /// No description provided for @settingsBandNone.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parear pulseira'**
  String get settingsBandNone;

  /// No description provided for @settingsBandConnected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conectada'**
  String get settingsBandConnected;

  /// No description provided for @settingsBandDisconnected.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desconectada'**
  String get settingsBandDisconnected;

  /// No description provided for @settingsWrist.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulso em que usa'**
  String get settingsWrist;

  /// No description provided for @settingsWristQuestion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Em qual braço está a pulseira?'**
  String get settingsWristQuestion;

  /// No description provided for @settingsWristNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'A escolha fica salva na sua conta. A pulseira continua contando os passos com o algoritmo do próprio firmware.'**
  String get settingsWristNote;

  /// No description provided for @settingsWristLeft.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esquerdo'**
  String get settingsWristLeft;

  /// No description provided for @settingsWristRight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Direito'**
  String get settingsWristRight;

  /// No description provided for @settingsVibration.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vibração'**
  String get settingsVibration;

  /// No description provided for @settingsVibrationUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'A versão atual da pulseira não permite ajustar a intensidade de vibração pelo app.'**
  String get settingsVibrationUnavailable;

  /// No description provided for @settingsBandPairFirst.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pareie uma pulseira para escolher o pulso.'**
  String get settingsBandPairFirst;

  /// No description provided for @settingsBandVersion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Versão da pulseira'**
  String get settingsBandVersion;

  /// No description provided for @settingsSearch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Buscar um ajuste'**
  String get settingsSearch;

  /// No description provided for @settingsAppVersion.
  ///
  /// In pt_BR, this message translates to:
  /// **'BYND · versão {version}'**
  String settingsAppVersion(String version);

  /// No description provided for @settingsSearchEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum ajuste encontrado.'**
  String get settingsSearchEmpty;

  /// No description provided for @settingsVibrationHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'A vibração é usada no despertador e nos avisos da pulseira.'**
  String get settingsVibrationHint;

  /// No description provided for @settingsBandSerial.
  ///
  /// In pt_BR, this message translates to:
  /// **'Número de série'**
  String get settingsBandSerial;

  /// No description provided for @settingsBandUpdate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizar a pulseira'**
  String get settingsBandUpdate;

  /// No description provided for @settingsBandReplace.
  ///
  /// In pt_BR, this message translates to:
  /// **'Parear outra pulseira'**
  String get settingsBandReplace;

  /// No description provided for @settingsBandUnpair.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desparear a pulseira'**
  String get settingsBandUnpair;

  /// No description provided for @settingsBandRestart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reiniciar a pulseira'**
  String get settingsBandRestart;

  /// No description provided for @settingsBandSafety.
  ///
  /// In pt_BR, this message translates to:
  /// **'Segurança e normas'**
  String get settingsBandSafety;

  /// No description provided for @settingsSafetyCareTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Cuide da sua pulseira'**
  String get settingsSafetyCareTitle;

  /// No description provided for @settingsSafetyCare.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mantenha os sensores e a pele limpos e secos. Retire a pulseira se sentir irritação e siga as instruções do seu modelo.'**
  String get settingsSafetyCare;

  /// No description provided for @settingsSafetyChargingTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carregamento'**
  String get settingsSafetyChargingTitle;

  /// No description provided for @settingsSafetyCharging.
  ///
  /// In pt_BR, this message translates to:
  /// **'Use o carregador indicado pelo fabricante. Não carregue a pulseira molhada.'**
  String get settingsSafetyCharging;

  /// No description provided for @settingsSafetyData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desparear a pulseira mantém os dados que já foram sincronizados na sua conta. A exclusão de registros locais depende do suporte do firmware.'**
  String get settingsSafetyData;

  /// No description provided for @settingsSafetyUpdatesTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizações'**
  String get settingsSafetyUpdatesTitle;

  /// No description provided for @settingsSafetyUpdates.
  ///
  /// In pt_BR, this message translates to:
  /// **'Use apenas atualizações publicadas para o seu modelo e mantenha o celular e a pulseira carregados e próximos durante a instalação.'**
  String get settingsSafetyUpdates;

  /// No description provided for @settingsSafetyRegulatoryTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Informações regulatórias'**
  String get settingsSafetyRegulatoryTitle;

  /// No description provided for @settingsSafetyRegulatory.
  ///
  /// In pt_BR, this message translates to:
  /// **'Consulte a embalagem e o manual do fabricante para certificações e limites de uso do seu modelo.'**
  String get settingsSafetyRegulatory;

  /// No description provided for @settingsUnpairTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desparear a pulseira?'**
  String get settingsUnpairTitle;

  /// No description provided for @settingsUnpairBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desparear mantém os dados sincronizados na conta e não apaga a pulseira. Antes de passá-la para outra pessoa, sincronize os dados e confirme a restauração de fábrica da pulseira.'**
  String get settingsUnpairBody;

  /// No description provided for @settingsUnpairConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desparear'**
  String get settingsUnpairConfirm;

  /// No description provided for @settingsUnpairSuccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira despareada.'**
  String get settingsUnpairSuccess;

  /// No description provided for @settingsRestartTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reiniciar a pulseira?'**
  String get settingsRestartTitle;

  /// No description provided for @settingsRestartBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'A conexão será interrompida por alguns instantes. Seus dados ficam guardados.'**
  String get settingsRestartBody;

  /// No description provided for @settingsRestartConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reiniciar'**
  String get settingsRestartConfirm;

  /// No description provided for @settingsRestartSuccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reinício confirmado pela pulseira.'**
  String get settingsRestartSuccess;

  /// No description provided for @settingsSleepNotices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos do Sono'**
  String get settingsSleepNotices;

  /// No description provided for @settingsRecoveryNotices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos da Recuperação'**
  String get settingsRecoveryNotices;

  /// No description provided for @settingsEnergyNotices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos da Energia'**
  String get settingsEnergyNotices;

  /// No description provided for @settingsLabNotices.
  ///
  /// In pt_BR, this message translates to:
  /// **'Avisos do BYND Labs'**
  String get settingsLabNotices;

  /// No description provided for @settingsWindDown.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hora de desacelerar'**
  String get settingsWindDown;

  /// No description provided for @settingsWindDownLead.
  ///
  /// In pt_BR, this message translates to:
  /// **'{minutes} min antes de deitar'**
  String settingsWindDownLead(int minutes);

  /// No description provided for @settingsMorningSummary.
  ///
  /// In pt_BR, this message translates to:
  /// **'Resumo da manhã'**
  String get settingsMorningSummary;

  /// No description provided for @settingsEnergyPeak.
  ///
  /// In pt_BR, this message translates to:
  /// **'Hora do pico'**
  String get settingsEnergyPeak;

  /// No description provided for @settingsEnergyDip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pausa no vale'**
  String get settingsEnergyDip;

  /// No description provided for @settingsNextLabTest.
  ///
  /// In pt_BR, this message translates to:
  /// **'Próximo exame'**
  String get settingsNextLabTest;

  /// No description provided for @settingsLabMarker.
  ///
  /// In pt_BR, this message translates to:
  /// **'Marcador fora da faixa'**
  String get settingsLabMarker;

  /// No description provided for @settingsAddReminder.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar lembrete'**
  String get settingsAddReminder;

  /// No description provided for @settingsNotificationPermission.
  ///
  /// In pt_BR, this message translates to:
  /// **'Permita as notificações do BYND nos ajustes do celular para ativar o lembrete.'**
  String get settingsNotificationPermission;

  /// No description provided for @settingsReminderError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível atualizar o lembrete. Tente novamente.'**
  String get settingsReminderError;

  /// No description provided for @settingsReminderScheduleError.
  ///
  /// In pt_BR, this message translates to:
  /// **'O lembrete foi salvo, mas o celular não conseguiu atualizar a notificação.'**
  String get settingsReminderScheduleError;

  /// No description provided for @settingsYourData.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus dados'**
  String get settingsYourData;

  /// No description provided for @settingsSleepReport.
  ///
  /// In pt_BR, this message translates to:
  /// **'Relatório de sono para o médico'**
  String get settingsSleepReport;

  /// No description provided for @settingsSleepReportHint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Exporta as noites registradas e suas fases em PDF.'**
  String get settingsSleepReportHint;

  /// No description provided for @settingsReportEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma noite disponível para exportar.'**
  String get settingsReportEmpty;

  /// No description provided for @settingsReportError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível exportar o relatório.'**
  String get settingsReportError;

  /// No description provided for @settingsFaceId.
  ///
  /// In pt_BR, this message translates to:
  /// **'Entrar com Face ID'**
  String get settingsFaceId;

  /// No description provided for @settingsFaceIdReason.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confirme sua identidade para abrir a sessão salva neste iPhone.'**
  String get settingsFaceIdReason;

  /// No description provided for @settingsFaceIdUnlock.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desbloquear com Face ID'**
  String get settingsFaceIdUnlock;

  /// No description provided for @settingsFaceIdError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível confirmar com o Face ID. Tente novamente ou entre com e-mail.'**
  String get settingsFaceIdError;

  /// No description provided for @settingsFaceIdUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Disponível em um iPhone com Face ID configurado.'**
  String get settingsFaceIdUnavailable;

  /// No description provided for @settingsEmailNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'O e-mail com que você entra no app.'**
  String get settingsEmailNote;

  /// No description provided for @settingsEmailVerify.
  ///
  /// In pt_BR, this message translates to:
  /// **'Enviaremos um código para seu e-mail atual e outro para o novo endereço.'**
  String get settingsEmailVerify;

  /// No description provided for @settingsCurrentCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código do e-mail atual'**
  String get settingsCurrentCode;

  /// No description provided for @settingsNewCode.
  ///
  /// In pt_BR, this message translates to:
  /// **'Código do novo e-mail'**
  String get settingsNewCode;

  /// No description provided for @settingsEmailSaved.
  ///
  /// In pt_BR, this message translates to:
  /// **'E-mail atualizado.'**
  String get settingsEmailSaved;

  /// No description provided for @settingsEmailSendError.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível enviar os códigos. Confira o endereço e tente novamente em um minuto.'**
  String get settingsEmailSendError;

  /// No description provided for @settingsEmailConflict.
  ///
  /// In pt_BR, this message translates to:
  /// **'Este endereço já está em uso.'**
  String get settingsEmailConflict;

  /// No description provided for @settingsUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Indisponível nesta versão'**
  String get settingsUnavailable;

  /// No description provided for @goalSetupDeviceNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu progresso usa os registros disponíveis na pulseira e no Diário.'**
  String get goalSetupDeviceNote;

  /// No description provided for @goalSetupReview.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revise o que vai acompanhar'**
  String get goalSetupReview;

  /// No description provided for @goalPhases.
  ///
  /// In pt_BR, this message translates to:
  /// **'Etapas do plano'**
  String get goalPhases;

  /// No description provided for @goalPhaseStart.
  ///
  /// In pt_BR, this message translates to:
  /// **'Começar a rotina'**
  String get goalPhaseStart;

  /// No description provided for @goalPhaseBuild.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ganhar constância'**
  String get goalPhaseBuild;

  /// No description provided for @goalPhaseReview.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revisar o progresso'**
  String get goalPhaseReview;

  /// No description provided for @goalPhaseStartBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nos primeiros 7 dias, registre sua rotina e veja quais metas cabem no seu dia.'**
  String get goalPhaseStartBody;

  /// No description provided for @goalPhaseBuildBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nas duas semanas seguintes, acompanhe suas metas e repita o que funcionou.'**
  String get goalPhaseBuildBody;

  /// No description provided for @goalPhaseReviewBody.
  ///
  /// In pt_BR, this message translates to:
  /// **'A partir da quarta semana, confira seus registros e ajuste as metas se precisar.'**
  String get goalPhaseReviewBody;

  /// No description provided for @goalGenerate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Montar meu plano'**
  String get goalGenerate;

  /// No description provided for @goalGenerateError.
  ///
  /// In pt_BR, this message translates to:
  /// **'O Atlas não conseguiu montar o plano agora. Tente novamente.'**
  String get goalGenerateError;

  /// No description provided for @goalDraftDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'O Atlas usa as respostas desta etapa para montar as metas e ações. Você pode revisar antes de salvar.'**
  String get goalDraftDescription;

  /// No description provided for @goalWeekOne.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semana 1'**
  String get goalWeekOne;

  /// No description provided for @goalWeekTwo.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semanas 2 e 3'**
  String get goalWeekTwo;

  /// No description provided for @goalWeekFour.
  ///
  /// In pt_BR, this message translates to:
  /// **'Semana 4 em diante'**
  String get goalWeekFour;

  /// No description provided for @helpFeatureUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'O recurso descrito neste artigo ainda não está disponível neste app.'**
  String get helpFeatureUnavailable;

  /// No description provided for @helpOpenEmail.
  ///
  /// In pt_BR, this message translates to:
  /// **'Alterar e-mail'**
  String get helpOpenEmail;

  /// No description provided for @helpOpenBandWrist.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulso em que usa'**
  String get helpOpenBandWrist;

  /// No description provided for @helpOpenBandVibration.
  ///
  /// In pt_BR, this message translates to:
  /// **'Vibração'**
  String get helpOpenBandVibration;

  /// No description provided for @goalQuestionMultiple.
  ///
  /// In pt_BR, this message translates to:
  /// **'Escolha as opções que combinam com você.'**
  String get goalQuestionMultiple;

  /// No description provided for @helpNoBodyAlert.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum alerta do corpo para o dia selecionado.'**
  String get helpNoBodyAlert;

  /// No description provided for @helpPPGHistory.
  ///
  /// In pt_BR, this message translates to:
  /// **'Histórico de PPG'**
  String get helpPPGHistory;

  /// No description provided for @settingsOperationUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta operação ainda não está disponível para esta pulseira.'**
  String get settingsOperationUnavailable;

  /// No description provided for @deviceFirmwareInstallUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Você pode consultar as versões. A instalação ainda não está disponível para esta pulseira.'**
  String get deviceFirmwareInstallUnavailable;

  /// No description provided for @deviceEraseUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta pulseira só permite apagar históricos inteiros. A opção para apagar somente os registros não sincronizados está indisponível.'**
  String get deviceEraseUnavailable;

  /// No description provided for @deviceEraseTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar dados da pulseira'**
  String get deviceEraseTitle;

  /// No description provided for @deviceEraseDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apaga os batimentos e o sono guardados na pulseira que ainda não foram enviados. Não dá para recuperar.'**
  String get deviceEraseDescription;

  /// No description provided for @deviceEraseConfirmTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar dados da pulseira?'**
  String get deviceEraseConfirmTitle;

  /// No description provided for @deviceEraseConfirmation.
  ///
  /// In pt_BR, this message translates to:
  /// **'Os batimentos e o sono que ainda não foram enviados serão apagados. Não dá para recuperar. Os dados já sincronizados com sua conta ficam guardados.'**
  String get deviceEraseConfirmation;

  /// No description provided for @deviceEraseConfirm.
  ///
  /// In pt_BR, this message translates to:
  /// **'Apagar dados'**
  String get deviceEraseConfirm;

  /// No description provided for @deviceEraseSuccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registros não sincronizados apagados da pulseira.'**
  String get deviceEraseSuccess;

  /// No description provided for @deviceFirmwareAction.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizar o firmware'**
  String get deviceFirmwareAction;

  /// No description provided for @deviceFirmwareActionDescription.
  ///
  /// In pt_BR, this message translates to:
  /// **'Consulta a versão atual e procura atualizações para a pulseira.'**
  String get deviceFirmwareActionDescription;

  /// No description provided for @deviceFirmwareConfirmTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizar a pulseira?'**
  String get deviceFirmwareConfirmTitle;

  /// No description provided for @deviceFirmwareConfirmMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mantenha a pulseira perto do celular e não feche o app durante a atualização. A bateria precisa estar em pelo menos 30%.'**
  String get deviceFirmwareConfirmMessage;

  /// No description provided for @deviceFirmwareInstall.
  ///
  /// In pt_BR, this message translates to:
  /// **'Instalar atualização'**
  String get deviceFirmwareInstall;

  /// No description provided for @deviceHardwareDemoNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Demonstração: nenhuma pulseira física será alterada.'**
  String get deviceHardwareDemoNotice;

  /// No description provided for @deviceFirmwareInstalling.
  ///
  /// In pt_BR, this message translates to:
  /// **'Atualizando…'**
  String get deviceFirmwareInstalling;

  /// No description provided for @deviceFirmwareChecking.
  ///
  /// In pt_BR, this message translates to:
  /// **'Verificando atualização…'**
  String get deviceFirmwareChecking;

  /// No description provided for @deviceFirmwareCheckFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível verificar ou instalar a atualização.'**
  String get deviceFirmwareCheckFailed;

  /// No description provided for @deviceFirmwareNewVersion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Uma nova versão chegou.'**
  String get deviceFirmwareNewVersion;

  /// No description provided for @deviceFirmwareInstalled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira atualizada.'**
  String get deviceFirmwareInstalled;

  /// No description provided for @deviceFirmwareUpToDate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma atualização disponível.'**
  String get deviceFirmwareUpToDate;

  /// No description provided for @deviceFirmwareCurrentVersion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Versão atual · {version}'**
  String deviceFirmwareCurrentVersion(String version);

  /// No description provided for @deviceFirmwareReleaseVersion.
  ///
  /// In pt_BR, this message translates to:
  /// **'Versão {version}'**
  String deviceFirmwareReleaseVersion(String version);

  /// No description provided for @deviceFirmwareWait.
  ///
  /// In pt_BR, this message translates to:
  /// **'Aguarde…'**
  String get deviceFirmwareWait;

  /// No description provided for @deviceFirmwareRetry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Verificar novamente'**
  String get deviceFirmwareRetry;

  /// No description provided for @deviceFirmwareDemoNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modo demonstração · firmware de referência 2.4.1.'**
  String get deviceFirmwareDemoNote;

  /// No description provided for @devicePairingHeadline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua BYND, por perto.'**
  String get devicePairingHeadline;

  /// No description provided for @devicePairingInstructions.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ative o Bluetooth e aproxime a pulseira carregada do celular. Selecione sua pulseira quando ela aparecer.'**
  String get devicePairingInstructions;

  /// No description provided for @devicePairingDemoNotice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Modo demonstração. As pulseiras abaixo são simuladas.'**
  String get devicePairingDemoNotice;

  /// No description provided for @devicePairingScanning.
  ///
  /// In pt_BR, this message translates to:
  /// **'Procurando pulseiras…'**
  String get devicePairingScanning;

  /// No description provided for @deviceQuestionnaireTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Questionário corporal'**
  String get deviceQuestionnaireTitle;

  /// No description provided for @deviceQuestionnaireMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'Para parear a pulseira, conclua o questionário corporal ou pule por enquanto. Deseja pular e continuar o pareamento?'**
  String get deviceQuestionnaireMessage;

  /// No description provided for @deviceQuestionnaireSkip.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pular e parear'**
  String get deviceQuestionnaireSkip;

  /// No description provided for @deviceScanLocationDisabled.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ative a localização para procurar pulseiras nesta versão do Android.'**
  String get deviceScanLocationDisabled;

  /// No description provided for @deviceBluetoothUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'O Bluetooth da pulseira não está disponível neste aparelho ou nesta versão do app.'**
  String get deviceBluetoothUnavailable;

  /// No description provided for @deviceBluetoothAccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ative o Bluetooth e permita o acesso da BYND nos ajustes.'**
  String get deviceBluetoothAccess;

  /// No description provided for @deviceBluetoothDenied.
  ///
  /// In pt_BR, this message translates to:
  /// **'Permita o acesso da BYND ao Bluetooth nos ajustes e busque novamente.'**
  String get deviceBluetoothDenied;

  /// No description provided for @deviceBluetoothOff.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ative o Bluetooth e busque novamente.'**
  String get deviceBluetoothOff;

  /// No description provided for @deviceServiceMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'O dispositivo não oferece o serviço necessário. Selecione uma pulseira BYND compatível.'**
  String get deviceServiceMissing;

  /// No description provided for @devicePairingBusy.
  ///
  /// In pt_BR, this message translates to:
  /// **'Outra operação está em andamento na pulseira. Aguarde o término e tente novamente.'**
  String get devicePairingBusy;

  /// No description provided for @devicePairingConnectionFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível conectar. Se a pulseira estiver conectada a outro celular, desconecte-a dele e tente novamente.'**
  String get devicePairingConnectionFailed;

  /// No description provided for @deviceCharacteristicReadFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível ler as características Bluetooth da pulseira. Mantenha-a por perto e reconecte.'**
  String get deviceCharacteristicReadFailed;

  /// No description provided for @deviceCharacteristicMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'A pulseira não oferece os canais Bluetooth necessários para comandos e atualizações. Confira o dispositivo selecionado.'**
  String get deviceCharacteristicMissing;

  /// No description provided for @deviceInfoInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível ler as informações enviadas pela pulseira. Reconecte e tente novamente.'**
  String get deviceInfoInvalid;

  /// No description provided for @deviceServiceDiscoveryFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível ler os serviços Bluetooth da pulseira. Aproxime-a e tente novamente.'**
  String get deviceServiceDiscoveryFailed;

  /// No description provided for @deviceNotificationFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'A conexão foi feita, mas a pulseira não conseguiu enviar atualizações. Reconecte e tente novamente.'**
  String get deviceNotificationFailed;

  /// No description provided for @deviceIdentityMismatch.
  ///
  /// In pt_BR, this message translates to:
  /// **'Esta pulseira não corresponde à vinculada à sua conta. Selecione a pulseira vinculada.'**
  String get deviceIdentityMismatch;

  /// No description provided for @devicePairingTimedOut.
  ///
  /// In pt_BR, this message translates to:
  /// **'A conexão demorou demais. Aproxime a pulseira e tente novamente.'**
  String get devicePairingTimedOut;

  /// No description provided for @deviceIdentityFailed.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível identificar a pulseira. Confira o dispositivo e busque novamente.'**
  String get deviceIdentityFailed;

  /// No description provided for @deviceConnectionLost.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível conectar à pulseira. Mantenha-a por perto e busque novamente.'**
  String get deviceConnectionLost;

  /// No description provided for @deviceBindingConflict.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira se a pulseira está vinculada a outra conta. Se estiver, desvincule-a nessa conta primeiro.'**
  String get deviceBindingConflict;

  /// No description provided for @deviceBindingRejected.
  ///
  /// In pt_BR, this message translates to:
  /// **'O servidor não validou o pareamento. Confira a configuração da conta e os dados da pulseira.'**
  String get deviceBindingRejected;

  /// No description provided for @deviceBindingUnavailable.
  ///
  /// In pt_BR, this message translates to:
  /// **'Não foi possível vincular a pulseira à conta. Tente novamente mais tarde.'**
  String get deviceBindingUnavailable;

  /// No description provided for @devicePairedPending.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira pareada. Atualize para sincronizar o estado.'**
  String get devicePairedPending;

  /// No description provided for @devicePairingConnecting.
  ///
  /// In pt_BR, this message translates to:
  /// **'Conectando pulseira…'**
  String get devicePairingConnecting;

  /// No description provided for @devicePairingEmpty.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum dispositivo Bluetooth encontrado. Confira o Bluetooth, aproxime sua pulseira e tente novamente.'**
  String get devicePairingEmpty;

  /// No description provided for @devicePairingRescan.
  ///
  /// In pt_BR, this message translates to:
  /// **'Procurar novamente'**
  String get devicePairingRescan;

  /// No description provided for @devicePairingUnnamedDevice.
  ///
  /// In pt_BR, this message translates to:
  /// **'Dispositivo sem nome'**
  String get devicePairingUnnamedDevice;

  /// No description provided for @devicePairingConnect.
  ///
  /// In pt_BR, this message translates to:
  /// **'Toque para conectar'**
  String get devicePairingConnect;

  /// No description provided for @devicePairingStrongSignal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinal forte'**
  String get devicePairingStrongSignal;

  /// No description provided for @devicePairingModerateSignal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinal moderado'**
  String get devicePairingModerateSignal;

  /// No description provided for @devicePairingWeakSignal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sinal fraco'**
  String get devicePairingWeakSignal;

  /// No description provided for @devicePairingReplaceTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Substituir a pulseira?'**
  String get devicePairingReplaceTitle;

  /// No description provided for @devicePairingReplaceMessage.
  ///
  /// In pt_BR, this message translates to:
  /// **'{name} será a pulseira deste app. Os dados já sincronizados da sua pulseira atual ficam guardados.'**
  String devicePairingReplaceMessage(String name);

  /// No description provided for @devicePairingSuccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pulseira pareada.'**
  String get devicePairingSuccess;

  /// No description provided for @devicePairingDemoSuccess.
  ///
  /// In pt_BR, this message translates to:
  /// **'Demonstração: pulseira pareada.'**
  String get devicePairingDemoSuccess;

  /// No description provided for @goalPlanAnswers.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suas escolhas'**
  String get goalPlanAnswers;

  /// No description provided for @goalKickoffSleep.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acompanhe a hora de deitar e o sono desta semana. Comece pelos hábitos que você escolheu.'**
  String get goalKickoffSleep;

  /// No description provided for @goalKickoffMovement.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reserve um momento para se mexer no horário que você escolheu e acompanhe os passos da semana.'**
  String get goalKickoffMovement;

  /// No description provided for @goalKickoffMetabolism.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registre o peso no Perfil e acompanhe os minutos ativos conforme as metas que você selecionou.'**
  String get goalKickoffMetabolism;

  /// No description provided for @goalKickoffMind.
  ///
  /// In pt_BR, this message translates to:
  /// **'Experimente a pausa que você escolheu e registre quando conseguiu fazê-la.'**
  String get goalKickoffMind;

  /// No description provided for @goalKickoffGlp.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registre no Diário as doses já previstas no seu tratamento. Use o plano para acompanhar os registros.'**
  String get goalKickoffGlp;

  /// No description provided for @goalKickoffCycle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registre no Diário os sintomas ou o início do ciclo quando acontecerem.'**
  String get goalKickoffCycle;

  /// No description provided for @settingsPairRequired.
  ///
  /// In pt_BR, this message translates to:
  /// **'Pareie uma pulseira para continuar.'**
  String get settingsPairRequired;

  /// No description provided for @metTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metabolismo'**
  String get metTitle;

  /// No description provided for @metEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Refeições, gasto e metas de nutrição'**
  String get metEntry;

  /// No description provided for @metCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'Calorias'**
  String get metCalories;

  /// No description provided for @metProtein.
  ///
  /// In pt_BR, this message translates to:
  /// **'Proteína'**
  String get metProtein;

  /// No description provided for @metFiber.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fibra'**
  String get metFiber;

  /// No description provided for @metFiberGrams.
  ///
  /// In pt_BR, this message translates to:
  /// **'Fibra (g)'**
  String get metFiberGrams;

  /// No description provided for @metCarbs.
  ///
  /// In pt_BR, this message translates to:
  /// **'Carboidratos'**
  String get metCarbs;

  /// No description provided for @metFat.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gordura'**
  String get metFat;

  /// No description provided for @metTargets.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metas de nutrição'**
  String get metTargets;

  /// No description provided for @metPlanTargetsSource.
  ///
  /// In pt_BR, this message translates to:
  /// **'Metas do seu plano de Nutrição'**
  String get metPlanTargetsSource;

  /// No description provided for @metOpenNutritionPlan.
  ///
  /// In pt_BR, this message translates to:
  /// **'Abrir plano de Nutrição'**
  String get metOpenNutritionPlan;

  /// No description provided for @metPlanTargetsNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Edite no plano as metas vinculadas. As metas pessoais são usadas quando o plano não define aquele nutriente.'**
  String get metPlanTargetsNote;

  /// No description provided for @metTargetsNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Defina suas próprias metas. Deixe um campo vazio para usar o registro sem meta.'**
  String get metTargetsNote;

  /// No description provided for @metTargetInvalid.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira os valores das metas de nutrição.'**
  String get metTargetInvalid;

  /// No description provided for @metShowCalories.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mostrar calorias'**
  String get metShowCalories;

  /// No description provided for @metPlate.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seu prato'**
  String get metPlate;

  /// No description provided for @metLoggedIntake.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ingestão registrada'**
  String get metLoggedIntake;

  /// No description provided for @metLoggedBalance.
  ///
  /// In pt_BR, this message translates to:
  /// **'Saldo registrado'**
  String get metLoggedBalance;

  /// No description provided for @metExpenditure.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gasto informado'**
  String get metExpenditure;

  /// No description provided for @metBasal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gasto basal'**
  String get metBasal;

  /// No description provided for @metActive.
  ///
  /// In pt_BR, this message translates to:
  /// **'Gasto ativo'**
  String get metActive;

  /// No description provided for @metEnergyMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'O saldo precisa do gasto basal e ativo do mesmo dia. Calorias de treinos individuais aparecem em Atividades.'**
  String get metEnergyMissing;

  /// No description provided for @metIntakeMissing.
  ///
  /// In pt_BR, this message translates to:
  /// **'O saldo aparece quando todas as refeições registradas têm calorias informadas.'**
  String get metIntakeMissing;

  /// No description provided for @metBalanceNote.
  ///
  /// In pt_BR, this message translates to:
  /// **'Diferença entre ingestão registrada e gasto informado. Refeições não registradas ficam de fora.'**
  String get metBalanceNote;

  /// No description provided for @metPartial.
  ///
  /// In pt_BR, this message translates to:
  /// **'Total parcial dos registros com este nutriente informado.'**
  String get metPartial;

  /// No description provided for @metMeals.
  ///
  /// In pt_BR, this message translates to:
  /// **'O que você comeu e bebeu'**
  String get metMeals;

  /// No description provided for @metNoMeals.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhuma refeição registrada neste dia.'**
  String get metNoMeals;

  /// No description provided for @metAddMeal.
  ///
  /// In pt_BR, this message translates to:
  /// **'Adicionar refeição'**
  String get metAddMeal;

  /// No description provided for @metActivities.
  ///
  /// In pt_BR, this message translates to:
  /// **'Seus exercícios'**
  String get metActivities;

  /// No description provided for @metNoActivities.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum treino registrado neste dia.'**
  String get metNoActivities;

  /// No description provided for @metRun.
  ///
  /// In pt_BR, this message translates to:
  /// **'Corrida'**
  String get metRun;

  /// No description provided for @metWalk.
  ///
  /// In pt_BR, this message translates to:
  /// **'Caminhada'**
  String get metWalk;

  /// No description provided for @metStrength.
  ///
  /// In pt_BR, this message translates to:
  /// **'Treino de força'**
  String get metStrength;

  /// No description provided for @metCycling.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ciclismo'**
  String get metCycling;

  /// No description provided for @metWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sua semana'**
  String get metWeek;

  /// No description provided for @metNoTrend.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ainda não há dados suficientes para esta série.'**
  String get metNoTrend;

  /// No description provided for @wellnessDirection.
  ///
  /// In pt_BR, this message translates to:
  /// **'Direção do dia'**
  String get wellnessDirection;

  /// No description provided for @wellnessAtlasDirection.
  ///
  /// In pt_BR, this message translates to:
  /// **'Prioridade escolhida pelo Atlas'**
  String get wellnessAtlasDirection;

  /// No description provided for @metDirectionLog.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registre uma refeição ou bebida no Diário para começar.'**
  String get metDirectionLog;

  /// No description provided for @metDirectionComplete.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revise as refeições registradas e preencha os dados nutricionais que você conhece.'**
  String get metDirectionComplete;

  /// No description provided for @metDirectionProtein.
  ///
  /// In pt_BR, this message translates to:
  /// **'Confira o registro de proteína em relação à meta que você definiu.'**
  String get metDirectionProtein;

  /// No description provided for @metDirectionWeek.
  ///
  /// In pt_BR, this message translates to:
  /// **'Compare os dias com dados na semana e veja quais registros estão completos.'**
  String get metDirectionWeek;

  /// No description provided for @rhythmTitle.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ritmo circadiano'**
  String get rhythmTitle;

  /// No description provided for @rhythmEntry.
  ///
  /// In pt_BR, this message translates to:
  /// **'Horários, regularidade e suas últimas noites'**
  String get rhythmEntry;

  /// No description provided for @rhythmShift.
  ///
  /// In pt_BR, this message translates to:
  /// **'Desvio do horário habitual'**
  String get rhythmShift;

  /// No description provided for @rhythmLater.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mais tarde que o habitual'**
  String get rhythmLater;

  /// No description provided for @rhythmEarlier.
  ///
  /// In pt_BR, this message translates to:
  /// **'Mais cedo que o habitual'**
  String get rhythmEarlier;

  /// No description provided for @rhythmStable.
  ///
  /// In pt_BR, this message translates to:
  /// **'No horário habitual'**
  String get rhythmStable;

  /// No description provided for @rhythmMainMetrics.
  ///
  /// In pt_BR, this message translates to:
  /// **'Principais métricas'**
  String get rhythmMainMetrics;

  /// No description provided for @rhythmBedtime.
  ///
  /// In pt_BR, this message translates to:
  /// **'Início da sessão de sono'**
  String get rhythmBedtime;

  /// No description provided for @rhythmMidpoint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ponto médio do sono'**
  String get rhythmMidpoint;

  /// No description provided for @rhythmUsualMidpoint.
  ///
  /// In pt_BR, this message translates to:
  /// **'Ponto médio habitual'**
  String get rhythmUsualMidpoint;

  /// No description provided for @rhythmWake.
  ///
  /// In pt_BR, this message translates to:
  /// **'Acordou'**
  String get rhythmWake;

  /// No description provided for @rhythmUsualWake.
  ///
  /// In pt_BR, this message translates to:
  /// **'Horário habitual de acordar'**
  String get rhythmUsualWake;

  /// No description provided for @rhythmWakeTarget.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de acordar'**
  String get rhythmWakeTarget;

  /// No description provided for @rhythmBedtimeTarget.
  ///
  /// In pt_BR, this message translates to:
  /// **'Meta de deitar'**
  String get rhythmBedtimeTarget;

  /// No description provided for @rhythmRegularity.
  ///
  /// In pt_BR, this message translates to:
  /// **'Variação habitual do ponto médio'**
  String get rhythmRegularity;

  /// No description provided for @rhythmRecentNights.
  ///
  /// In pt_BR, this message translates to:
  /// **'Suas últimas noites'**
  String get rhythmRecentNights;

  /// No description provided for @rhythmNoNight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Nenhum sono principal registrado neste dia.'**
  String get rhythmNoNight;

  /// No description provided for @rhythmNeedsBaseline.
  ///
  /// In pt_BR, this message translates to:
  /// **'Precisamos de pelo menos cinco noites completas e com horários comparáveis para mostrar um desvio.'**
  String get rhythmNeedsBaseline;

  /// No description provided for @rhythmBaselineCount.
  ///
  /// In pt_BR, this message translates to:
  /// **'Noites válidas usadas na comparação'**
  String get rhythmBaselineCount;

  /// No description provided for @rhythmPartialNight.
  ///
  /// In pt_BR, this message translates to:
  /// **'Registro parcial'**
  String get rhythmPartialNight;

  /// No description provided for @rhythmMethod.
  ///
  /// In pt_BR, this message translates to:
  /// **'A comparação usa até 14 noites anteriores no mesmo fuso. O ponto médio é a metade do intervalo entre o início estimado do sono e o fim da sessão. É uma estimativa de horário baseada no registro da pulseira.'**
  String get rhythmMethod;

  /// No description provided for @rhythmDirectionCollect.
  ///
  /// In pt_BR, this message translates to:
  /// **'Sincronize as próximas noites para criar uma referência do seu horário habitual.'**
  String get rhythmDirectionCollect;

  /// No description provided for @rhythmDirectionSteady.
  ///
  /// In pt_BR, this message translates to:
  /// **'Tente manter horários de sono e de acordar semelhantes ao longo da semana.'**
  String get rhythmDirectionSteady;

  /// No description provided for @rhythmDirectionWake.
  ///
  /// In pt_BR, this message translates to:
  /// **'Revise a meta de acordar que você definiu nos ajustes do Sono.'**
  String get rhythmDirectionWake;

  /// No description provided for @rhythmDirectionWindDown.
  ///
  /// In pt_BR, this message translates to:
  /// **'Reserve um tempo para desacelerar antes de dormir.'**
  String get rhythmDirectionWindDown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
