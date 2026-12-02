/// 시나리오형 자가진단. 고른 뒤 안내를 보고, 끝나면 피드백·견종 추천으로 간다. 점수는 화면에 두지 않는다.
import 'package:flutter/material.dart';

import '../../data/abandonment_api_client.dart';
import '../../data/dogs_api_client.dart';
import '../../data/open_dog_registry_client.dart';
import '../../diagnosis/guide/readiness_guide_service.dart';
import '../../diagnosis/scenario/diagnosis_scenario.dart';
import '../../diagnosis/scenario/diagnosis_scenes.dart';
import '../shared/home_action_button.dart';
import 'diagnosis_feedback_page.dart';

const _sectionNames = ['생활', '경제', '돌봄 책임'];

/// 회원 전용 시나리오 진단 화면. 채점·입양 허가 문구를 넣지 않는다.
class ScenarioDiagnosisPage extends StatefulWidget {
  /// scene은 예전 const 생성자와 핫 리로드 호환용. 비우면 scenes 또는 기본 목록을 쓴다.
  const ScenarioDiagnosisPage({
    super.key,
    this.scene,
    this.scenes = const [],
    this.guideService,
    this.dogsApi,
    this.registry,
    this.abandonmentApi,
  });

  /// 예전 단일 장면 인자. 핫 리로드 시 필드 제거를 막기 위해 남긴다.
  final DiagnosisScene? scene;

  /// 비우면 scene 하나, 그것도 없으면 기본 장면 목록을 쓴다. 테스트에서만 짧게 넣는다.
  final List<DiagnosisScene> scenes;
  final ReadinessGuideService? guideService;
  final DogsApiClient? dogsApi;
  final OpenDogRegistryClient? registry;
  final AbandonmentApiClient? abandonmentApi;

  @override
  State<ScenarioDiagnosisPage> createState() => _ScenarioDiagnosisPageState();
}

class _ScenarioDiagnosisPageState extends State<ScenarioDiagnosisPage> {
  final _scrollController = ScrollController();
  // scenes가 있으면 그걸, 없으면 예전 scene 하나, 둘 다 없으면 기본 목록.
  late final List<DiagnosisScene> _scenes = widget.scenes.isNotEmpty
      ? widget.scenes
      : widget.scene != null
      ? [widget.scene!]
      : diagnosisScenes;
  int _index = 0;
  final Map<String, String> _choiceByScene = {};

  DiagnosisScene get _scene => _scenes[_index];

  ScenarioChoice? get _choice {
    final id = _choiceByScene[_scene.id];
    if (id == null) return null;
    for (final item in _scene.choices) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool get _isLast => _index >= _scenes.length - 1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _select(String id) {
    setState(() => _choiceByScene[_scene.id] = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  void _goNext() {
    if (_choice == null) return;
    if (_isLast) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => DiagnosisFeedbackPage(
            choiceByScene: Map<String, String>.from(_choiceByScene),
            scenes: _scenes,
            guideService: widget.guideService,
            dogsApi: widget.dogsApi,
            registry: widget.registry,
            abandonmentApi: widget.abandonmentApi,
          ),
        ),
      );
      return;
    }
    setState(() => _index += 1);
    _scrollController.jumpTo(0);
  }

  void _goPrev() {
    if (_index == 0) return;
    setState(() => _index -= 1);
    _scrollController.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scene = _scene;
    final choice = _choice;
    final progress = (_index + 1) / _scenes.length;
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('자가진단'),
        backgroundColor: const Color(0xFFF3F8FC),
        actions: const [HomeActionButton(confirmBeforeLeaving: true)],
      ),
      body: Column(
        children: [
          _sectionProgress(theme, scene.section),
          LinearProgressIndicator(
            value: progress,
            minHeight: 4,
            color: const Color(0xFF438FB8),
            backgroundColor: const Color(0xFFE3ECF2),
          ),
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text(
                  '장면 ${_index + 1} / ${_scenes.length}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: const Color(0xFF438FB8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '점수를 매기지 않습니다. 입양 허가·거부가 아닙니다.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF5F7787),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  scene.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF263B4D),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  color: const Color(0xFFEAF1E8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      scene.story,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  scene.prompt,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in scene.choices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: _choiceByScene[scene.id] == item.id
                          ? const Color(0xFFEAF1E8)
                          : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: _choiceByScene[scene.id] == item.id
                              ? const Color(0xFF438FB8)
                              : const Color(0xFFE0EBF2),
                        ),
                      ),
                      child: InkWell(
                        key: Key('scenarioChoice_${item.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _select(item.id),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                _choiceByScene[scene.id] == item.id
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: const Color(0xFF438FB8),
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: const TextStyle(height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (choice != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: Color(0xFFE0EBF2)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '이 장면에서 생각해 볼 점',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF438FB8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            choice.reflection,
                            style: const TextStyle(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _index == 0 ? null : _goPrev,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('이전'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      key: const Key('scenarioNextButton'),
                      onPressed: choice == null ? null : _goNext,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: const Color(0xFF438FB8),
                      ),
                      child: Text(_isLast ? '진단 마치기' : '다음'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionProgress(ThemeData theme, String currentSection) {
    final currentIndex = _sectionNames.indexOf(currentSection);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Row(
        children: [
          for (var index = 0; index < _sectionNames.length; index++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == _sectionNames.length - 1 ? 0 : 6,
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: index <= currentIndex ? 1 : 0,
                        backgroundColor: const Color(0xFFE3ECF2),
                        color: const Color(0xFF438FB8),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _sectionNames[index],
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: index == currentIndex
                            ? const Color(0xFF438FB8)
                            : const Color(0xFF7A8790),
                        fontWeight: index == currentIndex
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
