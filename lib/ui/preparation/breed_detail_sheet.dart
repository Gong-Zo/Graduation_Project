/// 추천 견종 상세. Open Dog Registry 사진과 같은 이름의 보호동물 사진을 보여 준다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/abandonment_api_client.dart';
import '../../data/breed_ar_target.dart';
import '../../data/breed_encyclopedia.dart';
import '../../data/breed_match.dart';
import '../../data/breed_names_ko.dart';
import '../../data/dog_breed.dart';
import '../../data/open_dog_registry.dart';
import '../../data/open_dog_registry_client.dart';
import '../../data/rescued_dog.dart';
import '../adoption/nearby_rescued_dogs_page.dart';
import '../adoption_detail_page.dart';
import '../ar/breed_ar_photo_card.dart';
import '../ar/breed_live_ar_page.dart';
import '../ar/breed_photo_ar_page.dart';
import '../shared/app_page_route.dart';
import '../shared/network_dog_photo.dart';

/// 유튜브를 연다. 테스트에서는 이 함수를 바꿔 브라우저를 안 띄운다.
Future<bool> openEncyclopediaUrl(Uri uri) {
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// 자가점검 추천 목록에서 견종 한 마리에 대한 참고 정보.
Future<void> showBreedDetailSheet({
  required BuildContext context,
  required DogBreed breed,
  required BreedPreference preference,
  Future<bool> Function(Uri uri)? openUrl,
  OpenDogRegistryClient? registry,
  AbandonmentApiClient? abandonmentApi,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => BreedDetailSheet(
      breed: breed,
      preference: preference,
      openUrl: openUrl ?? openEncyclopediaUrl,
      registry: registry,
      abandonmentApi: abandonmentApi,
    ),
  );
}

class BreedDetailSheet extends StatefulWidget {
  const BreedDetailSheet({
    super.key,
    required this.breed,
    required this.preference,
    required this.openUrl,
    this.registry,
    this.abandonmentApi,
  });

  final DogBreed breed;
  final BreedPreference preference;
  final Future<bool> Function(Uri uri) openUrl;
  final OpenDogRegistryClient? registry;
  final AbandonmentApiClient? abandonmentApi;

  @override
  State<BreedDetailSheet> createState() => _BreedDetailSheetState();
}

class _BreedDetailSheetState extends State<BreedDetailSheet> {
  OpenDogRegistryBreed? _registryBreed;
  List<RescuedDog> _rescued = const [];
  bool _loadingPhotos = true;
  String? _photoError;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final registry = widget.registry ?? OpenDogRegistryClient();
    final abandonment = widget.abandonmentApi ?? AbandonmentApiClient();
    OpenDogRegistryBreed? registryBreed;
    List<RescuedDog> rescued = const [];
    String? error;
    try {
      registryBreed = await registry.findByName(widget.breed.name);
    } catch (e) {
      error = '$e';
    }
    try {
      rescued = await abandonment.fetchDogsForBreed(
        englishName: widget.breed.name,
      );
    } catch (_) {
      // 보호동물은 키가 없거나 막혀도 견종 사진은 보여 준다.
    }
    if (!mounted) return;
    setState(() {
      _registryBreed = registryBreed;
      _rescued = rescued;
      _photoError = error;
      _loadingPhotos = false;
    });
  }

  List<String> get _breedPhotos {
    final fromRegistry = _registryBreed?.photoUrls ?? const <String>[];
    if (fromRegistry.isNotEmpty) return fromRegistry.take(3).toList();
    if (widget.breed.imageLink.isNotEmpty) return [widget.breed.imageLink];
    return const [];
  }

  void _openPhotoAr() {
    final photos = _breedPhotos;
    if (photos.isEmpty) return;
    final targets = breedArTargetsFrom(
      breeds: [widget.breed.withImageLink(photos.first)],
      preference: widget.preference,
      extraPhotos: {widget.breed.name: photos},
    );
    Navigator.of(context).push(
      appPageRoute<void>(
        builder: (_) => BreedPhotoArPage(targets: targets),
      ),
    );
  }

  void _openLiveAr() {
    final photos = _breedPhotos;
    final targets = breedArTargetsFrom(
      breeds: [
        photos.isEmpty
            ? widget.breed
            : widget.breed.withImageLink(photos.first),
      ],
      preference: widget.preference,
      extraPhotos: {widget.breed.name: photos},
      requirePhoto: false,
    );
    Navigator.of(context).push(
      appPageRoute<void>(
        builder: (_) => BreedLiveArPage(
          targets: targets,
          initialId: widget.breed.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final videos = encyclopediaVideosFor(widget.breed.name);
    final covered = encyclopediaCovers(widget.breed.name);
    final display = breedDisplayName(widget.breed.name);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(display, style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                '견종 특성은 참고이며, 실제 성향은 개체마다 다릅니다. 입양 허가·거부가 아닙니다.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('breedDetailLiveArButton'),
                  onPressed: _openLiveAr,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('카메라로 이 친구 만나기'),
                ),
              ),
              const SizedBox(height: 12),
              if (_loadingPhotos)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(),
                ),
              if (_photoError != null && _breedPhotos.isEmpty)
                Text(
                  _photoError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFB96835),
                  ),
                ),
              if (_breedPhotos.isNotEmpty) ...[
                SizedBox(
                  height: 188,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _breedPhotos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) => BreedArPhotoCard(
                      photoUrl: _breedPhotos[index],
                      englishName: widget.breed.name,
                      width: 220,
                      height: 188,
                      qrSize: 64,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '견종 사진 · Open Dog Registry · 모서리 QR을 비추면 설명이 나와요',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF5F7787),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('breedDetailPhotoArButton'),
                    onPressed: _openPhotoAr,
                    icon: const Icon(Icons.view_in_ar_outlined),
                    label: const Text('이 사진에 비춰 설명 듣기'),
                  ),
                ),
                if (_registryBreed != null &&
                    _registryBreed!.shortDescription.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _registryBreed!.shortDescription,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _chip('활동량 ${widget.breed.energy}'),
                  _chip('짖음 ${widget.breed.barking}'),
                  _chip('털 빠짐 ${widget.breed.shedding}'),
                  _chip('미용 ${widget.breed.grooming}'),
                  _chip('훈련 ${widget.breed.trainability}'),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '자가점검과 맞춰 보기',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: const Color(0xFF438FB8),
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final line in breedFitLines(widget.breed, widget.preference))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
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
              const SizedBox(height: 16),
              Text(
                '지금 보호 중인 같은 견종',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _rescued.isEmpty
                    ? '최근 공고에서 이 견종 보호동물을 찾지 못했습니다. 입양 정보의 보호동물 목록에서도 볼 수 있습니다.'
                    : '공공데이터 유기동물 공고 사진입니다. 상태는 보호소에 확인해 주세요.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 10),
              for (final dog in _rescued)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RescuedPhotoTile(
                    dog: dog,
                    onTap: () {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      navigator.push(
                        appPageRoute<void>(
                          builder: (_) => AdoptionDetailPage(dog: dog),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      appPageRoute<void>(
                        builder: (_) => NearbyRescuedDogsPage(
                          englishNames: [widget.breed.name],
                          api: widget.abandonmentApi,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('집 근처에서 이 견종 보기'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '강형욱의 견종백과',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                covered
                    ? '보듬TV 견종백과에서 이 견종 제목으로 올라온 편입니다. 해당 영상을 유튜브에서 볼 수 있습니다.'
                    : '이 견종 제목의 견종백과 편은 아직 없습니다.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 10),
              for (final video in videos) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: NetworkDogPhoto(
                      url: video.thumbUri.toString(),
                      width: 72,
                      height: 54,
                    ),
                  ),
                  title: Text(video.title),
                  subtitle: const Text('유튜브에서 이 편 보기'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _open(context, video.watchUri),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label) {
    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: const Color(0xFFF3F8FC),
      side: BorderSide.none,
    );
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await widget.openUrl(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('영상을 열 수 없습니다. 유튜브 앱 또는 브라우저를 확인해 주세요.')),
      );
    }
  }
}

class _NetworkPhoto extends StatelessWidget {
  const _NetworkPhoto({
    required this.url,
    required this.width,
    required this.height,
  });

  final String url;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return NetworkDogPhoto(
      url: url,
      width: width,
      height: height,
      borderRadius: 12,
    );
  }
}

class _RescuedPhotoTile extends StatelessWidget {
  const _RescuedPhotoTile({required this.dog, required this.onTap});

  final RescuedDog dog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3F8FC),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              _NetworkPhoto(
                url: dog.imageUrl,
                width: 88,
                height: 88,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dog.breedName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (dog.processState.isNotEmpty) dog.processState,
                        if (dog.shelterName.isNotEmpty) dog.shelterName,
                      ].join(' · '),
                    ),
                    const SizedBox(height: 4),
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
            ],
          ),
        ),
      ),
    );
  }
}
