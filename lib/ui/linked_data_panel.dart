/// Dogs API로 견종을 찾고, 상세에서 Open Dog Registry·보호동물 사진을 연다.
import 'package:flutter/material.dart';

import '../data/abandonment_api_client.dart';
import '../data/breed_encyclopedia.dart';
import '../data/breed_match.dart';
import '../data/breed_names_ko.dart';
import '../data/dog_breed.dart';
import '../data/dogs_api_client.dart';
import '../data/korea_companion_breeds.dart';
import '../data/open_dog_registry_client.dart';
import '../diagnosis/care_profile.dart';
import '../diagnosis/survey/survey_scorer.dart';
import 'adoption/nearby_rescued_dogs_page.dart';
import 'preparation/breed_detail_sheet.dart';
import 'shared/app_page_route.dart';
import 'shared/network_dog_photo.dart';

/// 추천 목록은 Dogs API, 사진은 레지스트리와 유기동물 공고에서 가져온다.
class LinkedDataPanel extends StatefulWidget {
  const LinkedDataPanel({
    super.key,
    required this.profile,
    this.score,
    this.dogsApi,
    this.registry,
    this.abandonmentApi,
    this.openUrl,
  });

  final CareProfile profile;

  /// 있으면 점검 점수로 견종을 고른다. 화면에는 점수를 쓰지 않는다.
  final SurveyScore? score;
  final DogsApiClient? dogsApi;
  final OpenDogRegistryClient? registry;
  final AbandonmentApiClient? abandonmentApi;

  /// 견종백과 유튜브 열기. 테스트에서 브라우저를 막는다.
  final Future<bool> Function(Uri uri)? openUrl;

  @override
  State<LinkedDataPanel> createState() => _LinkedDataPanelState();
}

class _LinkedDataPanelState extends State<LinkedDataPanel> {
  final _nameController = TextEditingController();
  late final BreedPreference _preference = widget.score == null
      ? BreedPreference.fromProfile(widget.profile)
      : BreedPreference.fromCheck(
          profile: widget.profile,
          score: widget.score!,
        );
  List<DogBreed> _breeds = const [];
  String? _breedMessage;
  bool _loadingBreeds = false;

  @override
  void initState() {
    super.initState();
    _loadRecommendation();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  /// 생활 활동량으로 찾고, 국내 동반견만 남긴다. 모자라면 한국에서 흔한 이름으로 보강한다.
  Future<void> _loadRecommendation() async {
    setState(() {
      _loadingBreeds = true;
      _breedMessage = null;
    });
    try {
      final api = widget.dogsApi ?? DogsApiClient();
      final byName = <String, DogBreed>{};
      for (final energy in energyQueryOrder(_preference.energy)) {
        for (final breed in keepKoreaCompanionBreeds(
          await api.search(energy: energy),
        )) {
          byName[breed.name] = breed;
        }
        if (byName.length >= 5) break;
      }
      if (byName.length < 5) {
        final extras =
            koreaCompanionSearchNames[_preference.energy] ?? const <String>[];
        for (final name in extras) {
          for (final breed in keepKoreaCompanionBreeds(
            await api.search(name: name),
          )) {
            byName[breed.name] = breed;
          }
          if (byName.length >= 5) break;
        }
      }
      if (!mounted) return;
      final ranked = await _withRegistryPhotos(
        rankBreeds(byName.values.toList(), _preference),
      );
      if (!mounted) return;
      setState(() {
        _breeds = ranked;
        _breedMessage = ranked.isEmpty
            ? '국내에서 흔히 키우는 견종 중 조건에 맞는 견종이 없습니다.'
            : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _breedMessage = '$error');
    } finally {
      if (mounted) setState(() => _loadingBreeds = false);
    }
  }

  /// 목록 썸네일은 레지스트리 스튜디오 사진을 우선한다.
  Future<List<DogBreed>> _withRegistryPhotos(List<DogBreed> breeds) async {
    if (breeds.isEmpty) return breeds;
    try {
      final registry = widget.registry ?? OpenDogRegistryClient();
      return [
        for (final breed in breeds)
          breed.withImageLink(
            breed.imageLink.isNotEmpty
                ? breed.imageLink
                : await registry.primaryPhotoFor(breed.name),
          ),
      ];
    } catch (_) {
      return breeds;
    }
  }

  void _openDetail(DogBreed breed) {
    showBreedDetailSheet(
      context: context,
      breed: breed,
      preference: _preference,
      openUrl: widget.openUrl,
      registry: widget.registry,
      abandonmentApi: widget.abandonmentApi,
    );
  }

  Future<void> _searchByName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await _loadRecommendation();
      return;
    }
    setState(() {
      _loadingBreeds = true;
      _breedMessage = null;
    });
    try {
      final queries = englishBreedQueries(name);
      if (queries.isEmpty) {
        if (!mounted) return;
        setState(() {
          _breeds = const [];
          _breedMessage = '해당하는 견종 이름을 찾지 못했습니다. 영어 이름도 함께 적어 보세요.';
        });
        return;
      }
      final api = widget.dogsApi ?? DogsApiClient();
      final found = <String, DogBreed>{};
      for (final query in queries) {
        for (final breed in await api.search(name: query)) {
          found[breed.name] = breed;
        }
      }
      if (!mounted) return;
      final ranked = await _withRegistryPhotos(
        rankBreeds(found.values.toList(), _preference),
      );
      if (!mounted) return;
      setState(() {
        _breeds = ranked;
        _breedMessage = ranked.isEmpty ? '조건에 맞는 견종이 없습니다.' : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _breedMessage = '$error');
    } finally {
      if (mounted) setState(() => _loadingBreeds = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Card(
          color: const Color(0xFFEAF5FB),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(Icons.pets, color: Color(0xFF438FB8)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '생활에 맞는 견종 찾아보기',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _preference.summary,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
                const SizedBox(height: 8),
                const Text(
                  '국내에서 흔히 키우는 견종만 추천합니다. 브로홀머·마스티프 같은 희귀 대형견은 넣지 않습니다.',
                  style: TextStyle(
                    height: 1.45,
                    color: Color(0xFF4F84A7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: '견종 이름으로 검색',
                    hintText: '예: 푸들, 시바견, golden retriever',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _loadingBreeds ? null : _searchByName,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: const Color(0xFF438FB8),
                      side: const BorderSide(color: Color(0xFF438FB8)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('견종 검색'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_loadingBreeds) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          const Text('조건에 맞는 견종을 찾고 있어요.'),
        ],
        if (_breedMessage != null) ...[
          const SizedBox(height: 12),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFF718999)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_breedMessage!)),
                ],
              ),
            ),
          ),
        ],
        if (_breeds.isNotEmpty) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('nearbyRescuedDogsButton'),
            onPressed: () => Navigator.of(context).push(
              appPageRoute<void>(
                builder: (_) => NearbyRescuedDogsPage(
                  englishNames: [for (final breed in _breeds) breed.name],
                  api: widget.abandonmentApi,
                ),
              ),
            ),
            icon: const Icon(Icons.location_on_outlined),
            label: const Text('이 견종 보호동물 · 집 근처'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: const Color(0xFF438FB8),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '추천 견종과 같은 보호동물을 전국 또는 사는 시·군·구에서 볼 수 있습니다.',
            style: TextStyle(color: Color(0xFF5F7787), height: 1.4),
          ),
        ],
        for (final breed in _breeds) ...[
          const SizedBox(height: 12),
          Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE3ECF2)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => _openDetail(breed),
                    child: Row(
                      children: [
                        if (breed.imageLink.isNotEmpty) ...[
                          NetworkDogPhoto(
                            url: breed.imageLink,
                            width: 72,
                            height: 72,
                            borderRadius: 10,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            breedDisplayName(breed.name),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF3B82A8),
                              decoration: TextDecoration.underline,
                              decorationColor: const Color(0xFF3B82A8),
                            ),
                          ),
                        ),
                        if (encyclopediaCovers(breed.name))
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.ondemand_video_outlined,
                              size: 20,
                              color: Color(0xFF438FB8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _openDetail(breed),
                      child: const Text('상세정보'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _traitChip('활동량 ${breed.energy}'),
                      _traitChip('짖음 ${breed.barking}'),
                      _traitChip('털 빠짐 ${breed.shedding}'),
                      _traitChip('미용 ${breed.grooming}'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    breedFitLines(breed, _preference).every((line) => line.fits)
                        ? '평가 기준과 대체로 맞습니다.'
                        : '맞는 점과 안 맞을 수 있는 점',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: const Color(0xFF438FB8),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final line in breedFitLines(breed, _preference))
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            line.fits
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            size: 18,
                            color: line.fits
                                ? const Color(0xFF5A9ABF)
                                : const Color(0xFFB96835),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(line.text)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _traitChip(String label) {
    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: const Color(0xFFF3F8FC),
      side: BorderSide.none,
    );
  }
}
