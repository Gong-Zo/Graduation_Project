/// 추천 견종과 같은 보호동물. 전국 또는 저장한 집 근처 시군구 공고를 보여 준다.
import 'package:flutter/material.dart';

import '../../auth/auth_scope.dart';
import '../../data/abandonment_api_client.dart';
import '../../data/animal_shelter.dart';
import '../../data/breed_names_ko.dart';
import '../../data/rescued_dog.dart';
import '../../mypage/member_library_store.dart';
import '../adoption_detail_page.dart';
import '../mypage/library_scope.dart';
import '../shared/app_page_route.dart';
import '../shared/home_action_button.dart';
import '../shared/network_dog_photo.dart';

class NearbyRescuedDogsPage extends StatefulWidget {
  const NearbyRescuedDogsPage({
    super.key,
    required this.englishNames,
    this.api,
  });

  /// Dogs API 영어 견종 이름. 화면에는 한글을 붙인다.
  final List<String> englishNames;
  final AbandonmentApiClient? api;

  @override
  State<NearbyRescuedDogsPage> createState() => _NearbyRescuedDogsPageState();
}

class _NearbyRescuedDogsPageState extends State<NearbyRescuedDogsPage> {
  late final AbandonmentApiClient _api;
  List<RegionCode> _sido = const [];
  List<RegionCode> _sigungu = const [];
  List<RescuedDog> _dogs = const [];
  String? _sidoCode;
  String? _sigunguCode;
  bool _nearby = false;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? AbandonmentApiClient();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sido = await _api.fetchSido();
      final library = await _loadLibrary();
      var sidoCode = library.homeSidoCode;
      if (sidoCode.isEmpty || !_contains(sido, sidoCode)) {
        sidoCode = '';
      }
      var sigungu = const <RegionCode>[];
      var sigunguCode = library.homeSigunguCode;
      if (sidoCode.isNotEmpty) {
        sigungu = await _api.fetchSigungu(sidoCode);
        if (!_contains(sigungu, sigunguCode)) sigunguCode = '';
      } else {
        sigunguCode = '';
      }
      final nearby = library.hasHomeRegion && sidoCode.isNotEmpty;
      if (!mounted) return;
      setState(() {
        _sido = sido;
        _sidoCode = sidoCode.isEmpty ? null : sidoCode;
        _sigungu = sigungu;
        _sigunguCode = sigunguCode.isEmpty ? null : sigunguCode;
        _nearby = nearby;
      });
      await _loadDogs();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<MemberLibrary> _loadLibrary() async {
    final userId = AuthScope.maybeOf(context)?.session?.user?.id;
    if (userId == null) return const MemberLibrary();
    return LibraryScope.of(context).load(userId);
  }

  Future<void> _onSidoChanged(String? code) async {
    setState(() {
      _sidoCode = code;
      _sigunguCode = null;
      _sigungu = const [];
    });
    if (code == null || code.isEmpty) return;
    final list = await _api.fetchSigungu(code);
    if (!mounted) return;
    setState(() {
      _sigungu = list;
      _sigunguCode = list.isNotEmpty ? list.first.code : null;
    });
  }

  Future<void> _loadDogs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_nearby && (_sidoCode == null || _sidoCode!.isEmpty)) {
        if (!mounted) return;
        setState(() {
          _dogs = const [];
          _loading = false;
        });
        return;
      }
      final sidoName = _nameOf(_sido, _sidoCode);
      final sigunguName = _nameOf(_sigungu, _sigunguCode);
      final dogs = await _api.fetchDogsForBreeds(
        englishNames: widget.englishNames,
        uprCd: _nearby ? _sidoCode : null,
        orgCd: _nearby ? _sigunguCode : null,
        sidoName: _nearby ? sidoName : '',
        sigunguName: _nearby ? sigunguName : '',
      );
      if (!mounted) return;
      setState(() => _dogs = dogs);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveHome() async {
    final userId = AuthScope.maybeOf(context)?.session?.user?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('회원 로그인 후에 집 근처 지역을 저장할 수 있습니다.')),
      );
      return;
    }
    if (_sidoCode == null || _sidoCode!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('시도를 고른 뒤 저장해 주세요.')),
      );
      return;
    }
    final store = LibraryScope.of(context);
    final current = await store.load(userId);
    await store.save(
      userId,
      current.copyWith(
        homeSidoCode: _sidoCode,
        homeSidoName: _nameOf(_sido, _sidoCode),
        homeSigunguCode: _sigunguCode ?? '',
        homeSigunguName: _nameOf(_sigungu, _sigunguCode),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${_nameOf(_sido, _sidoCode)} ${_nameOf(_sigungu, _sigunguCode)}을(를) 집 근처로 저장했습니다.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('추천 견종 보호동물'),
        backgroundColor: const Color(0xFFF3F8FC),
        actions: const [HomeActionButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '추천 견종과 같은 이름의 최근 공고입니다. 입양 가능 여부는 보호소에 확인해 주세요.',
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final name in widget.englishNames)
                      Chip(
                        label: Text(breedDisplayName(name)),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: const Color(0xFFEAF5FB),
                        side: BorderSide.none,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('전국'),
                      icon: Icon(Icons.public),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('집 근처'),
                      icon: Icon(Icons.home_outlined),
                    ),
                  ],
                  selected: {_nearby},
                  onSelectionChanged: (values) {
                    setState(() => _nearby = values.first);
                    _loadDogs();
                  },
                ),
                if (_nearby) ...[
                  const SizedBox(height: 12),
                  if (_sido.isEmpty)
                    const Text('시도를 불러오는 중이거나, 공공데이터 키가 없습니다.')
                  else
                    DropdownButtonFormField<String>(
                      key: const Key('nearbySidoDropdown'),
                      value: _dropdownValue(_sidoCode, _sido),
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: '집 근처 · 시도'),
                      items: [
                        for (final item in _sido)
                          DropdownMenuItem(
                            value: item.code,
                            child: Text(item.name),
                          ),
                      ],
                      onChanged: (value) => _onSidoChanged(value),
                    ),
                  const SizedBox(height: 10),
                  if (_sigungu.isEmpty)
                    const Text('시도를 고르면 시군구가 나옵니다.')
                  else
                    DropdownButtonFormField<String>(
                      key: const Key('nearbySigunguDropdown'),
                      value: _dropdownValue(_sigunguCode, _sigungu),
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: '집 근처 · 시군구'),
                      items: [
                        for (final item in _sigungu)
                          DropdownMenuItem(
                            value: item.code,
                            child: Text(item.name),
                          ),
                      ],
                      onChanged: (value) => setState(() => _sigunguCode = value),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('nearbySaveHomeButton'),
                          onPressed: _saveHome,
                          child: const Text('이 지역을 집으로 저장'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          key: const Key('nearbySearchButton'),
                          onPressed: _loading ? null : _loadDogs,
                          child: const Text('이 지역 보기'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _list(theme)),
        ],
      ),
    );
  }

  Widget _list(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _Message(
        text: '보호동물 정보를 불러오지 못했습니다.\n$_error',
        action: '다시 시도',
        onPressed: _loadDogs,
      );
    }
    if (!_api.isConfigured) {
      return const _Message(text: '보호동물 정보를 보려면 공공데이터 API 키를 설정해 주세요.');
    }
    if (_nearby && (_sidoCode == null || _sidoCode!.isEmpty)) {
      return const _Message(text: '집 근처를 보려면 시·군·구를 고른 뒤 ‘이 지역 보기’를 눌러 주세요.');
    }
    if (_dogs.isEmpty) {
      return _Message(
        text: _nearby
            ? '이 지역에서 추천 견종 공고를 찾지 못했습니다. 전국으로 넓혀 보거나 다른 시군구를 골라 보세요.'
            : '최근 공고에서 추천 견종과 같은 보호동물을 찾지 못했습니다.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: _dogs.length,
      itemBuilder: (context, index) {
        final dog = _dogs[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _NearbyDogCard(
            dog: dog,
            onTap: () => Navigator.of(context).push(
              appPageRoute<void>(
                builder: (_) => AdoptionDetailPage(dog: dog),
              ),
            ),
          ),
        );
      },
    );
  }

  bool _contains(List<RegionCode> regions, String code) {
    if (code.isEmpty) return false;
    for (final item in regions) {
      if (item.code == code) return true;
    }
    return false;
  }

  String _nameOf(List<RegionCode> regions, String? code) {
    if (code == null) return '';
    for (final item in regions) {
      if (item.code == code) return item.name;
    }
    return '';
  }

  String? _dropdownValue(String? code, List<RegionCode> regions) {
    if (code == null) return null;
    return _contains(regions, code) ? code : null;
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action, this.onPressed});

  final String text;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (action != null && onPressed != null) ...[
              const SizedBox(height: 12),
              FilledButton(onPressed: onPressed, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _NearbyDogCard extends StatelessWidget {
  const _NearbyDogCard({required this.dog, required this.onTap});

  final RescuedDog dog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE3ECF2)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _thumb(dog.imageUrl),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dog.breedName.isEmpty ? '견종 정보 없음' : dog.breedName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${dog.age.isEmpty ? '나이 정보 없음' : dog.age} · ${dog.sexLabel}'
                      '${dog.processState.isEmpty ? '' : ' · ${dog.processState}'}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (dog.shelterName.isNotEmpty) dog.shelterName,
                        if (dog.shelterAddress.isNotEmpty) dog.shelterAddress,
                      ].join('\n'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF5F7787),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '상세정보',
                      style: TextStyle(
                        color: Color(0xFF438FB8),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb(String url) {
    return NetworkDogPhoto(url: url, width: 108, height: 108);
  }
}
