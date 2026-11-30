/// 시나리오형 자가진단 한 장면. 선택 후 안내만 하고 점수는 계산하지 않는다.
import 'package:flutter/material.dart';

import '../../diagnosis/scenario/diagnosis_scenario.dart';
import '../shared/feature_screen.dart';

/// 회원 전용 시나리오 진단 화면. 채점·입양 허가 문구를 넣지 않는다.
class ScenarioDiagnosisPage extends StatefulWidget {
  const ScenarioDiagnosisPage({super.key, this.scene = weekdayEmptyHomeScene});

  final DiagnosisScene scene;

  @override
  State<ScenarioDiagnosisPage> createState() => _ScenarioDiagnosisPageState();
}

class _ScenarioDiagnosisPageState extends State<ScenarioDiagnosisPage> {
  String? _choiceId;

  ScenarioChoice? get _choice {
    final id = _choiceId;
    if (id == null) return null;
    for (final item in widget.scene.choices) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scene = widget.scene;
    final choice = _choice;
    // 슬현 FeatureScreen 뼈대 위에 장면 카드·선택만 얹는다.
    return FeatureScreen(
      title: '자가진단',
      description: '점수를 매기지 않습니다.\n입양 허가·거부가 아닙니다.',
      icon: Icons.theater_comedy_outlined,
      children: [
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
                color: _choiceId == item.id
                    ? const Color(0xFFEAF1E8)
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: _choiceId == item.id
                        ? const Color(0xFF438FB8)
                        : const Color(0xFFE0EBF2),
                  ),
                ),
                child: InkWell(
                  key: Key('scenarioChoice_${item.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _choiceId = item.id),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _choiceId == item.id
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: const Color(0xFF438FB8),
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(item.label, style: const TextStyle(height: 1.4))),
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
                    Text(choice.reflection, style: const TextStyle(height: 1.5)),
                  ],
                ),
              ),
            ),
          ],
      ],
    );
  }
}
