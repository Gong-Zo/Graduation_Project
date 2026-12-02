/// 자가진단 시나리오. 점수를 내지 않고, 장면과 선택·안내만 담는다.
/// 입양 허가·거부를 말하지 않는다.

/// 한 장면의 선택지. 점수가 아니라 이후 안내 문장과 연결된다.
class ScenarioChoice {
  const ScenarioChoice({
    required this.id,
    required this.label,
    required this.reflection,
  });

  final String id;
  final String label;
  final String reflection;
}

/// 생활 한 장면을 이야기로 보여 주고 고르게 한다.
class DiagnosisScene {
  const DiagnosisScene({
    required this.id,
    required this.title,
    required this.story,
    required this.prompt,
    required this.choices,
    this.section = '생활',
  });

  final String id;
  final String title;
  final String story;
  final String prompt;
  final List<ScenarioChoice> choices;
  final String section;
}

/// 첫 예시 장면: 평일 퇴근 후 빈 집. 이후 장면은 같은 형식으로 붙이면 된다.
const weekdayEmptyHomeScene = DiagnosisScene(
  id: 'weekday_empty_home',
  title: '화요일 저녁, 빈 집',
  story:
      '지금은 화요일 저녁 7시입니다. 당신은 오늘도 아침 8시에 집을 나섰고, '
      '퇴근길까지 합치면 해가 기운 뒤에야 현관에 도착했습니다. '
      '문을 열면 아직 불은 꺼져 있고, 내일 아침에도 같은 시간표입니다.\n\n'
      '만약 이 집에 어린 반려견이 있다면, 평일 낮 동안 그 아이는 혼자 있게 됩니다. '
      '밥그릇은 그대로이고, 창밖의 소리만 이따금 들립니다.',
  prompt: '이 장면에서 당신의 평일 낮에 가장 가까운 쪽은 어느 쪽인가요?',
  choices: [
    ScenarioChoice(
      id: 'almost_together',
      label: '재택이거나 함께 있는 사람이 있어, 낮에 거의 혼자 두지 않는다',
      reflection:
          '낮에 사람이 있는 편이면 배변·분리 불안을 덜 걱정할 수 있습니다. '
          '그래도 산책·놀이 시간은 따로 있는지 한 번 더 그려 보면 좋습니다. '
          '이 안내는 입양 허가나 거부가 아닙니다.',
    ),
    ScenarioChoice(
      id: 'few_hours',
      label: '출근하지만, 혼자 있는 시간은 대략 3~4시간 안쪽이다',
      reflection:
          '몇 시간은 많은 개가 견딜 수 있는 공백이지만, 어린 개나 배변 훈련 중이면 '
          '중간에 한번 봐 줄 사람이나 낮 돌봄이 필요할 수 있습니다. '
          '점수는 내지 않으며, 입양 허가·거부가 아닙니다.',
    ),
    ScenarioChoice(
      id: 'workday_long',
      label: '출근하면 보통 5시간 넘게 집을 비운다',
      reflection:
          '긴 부재는 배변 실수, 짖음, 저녁에 몰린 산책 부담으로 이어지기 쉽습니다. '
          '펫시터·가족 교대·낮 돌봄을 현실에서 마련할 수 있는지 먼저 그려 보세요. '
          '이 안내는 입양 허가나 거부가 아닙니다.',
    ),
    ScenarioChoice(
      id: 'unsure',
      label: '지금은 얼마나 비울지 가늠하기 어렵다',
      reflection:
          '시간표가 아직 흔들리면, 한 주의 출근·수업·야근을 실제로 적어 보는 편이 안전합니다. '
          '숫자로 쪼개 보고 싶다면 자가점검 문항에서 같은 주제를 다시 볼 수 있습니다. '
          '이 안내는 입양 허가나 거부가 아닙니다.',
    ),
  ],
);
