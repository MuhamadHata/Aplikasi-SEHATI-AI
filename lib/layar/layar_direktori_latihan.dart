import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../inti/model/model_latihan.dart';
import '../inti/model/basis_data_latihan_lokal.dart';
import '../../inti/tema/design_tokens.dart';
import '../inti/layanan/layanan_api_latihan.dart';
import '../komponen/kartu_latihan.dart';

class ExerciseDirectoryScreen extends StatefulWidget {
  const ExerciseDirectoryScreen({super.key});

  @override
  State<ExerciseDirectoryScreen> createState() =>
      _ExerciseDirectoryScreenState();
}

class _ExerciseDirectoryScreenState extends State<ExerciseDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<ExerciseModel> _exercises = [];
  List<String> _bodyParts = [];
  String _selectedBodyPart = 'all';

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ExerciseModel> _localExercisesFallback({String? bodyPart, String? query}) {
    Iterable<LocalExercise> list = LocalExerciseDatabase.all;
    if (bodyPart != null && bodyPart.isNotEmpty && bodyPart != 'all') {
      final bp = bodyPart.toLowerCase();
      list = list.where((e) => e.bodyPart.toLowerCase() == bp);
    }
    if (query != null && query.isNotEmpty) {
      final q = query.toLowerCase();
      list = list.where((e) =>
          e.name.toLowerCase().contains(q) ||
          e.nameId.toLowerCase().contains(q) ||
          e.target.toLowerCase().contains(q) ||
          e.bodyPart.toLowerCase().contains(q));
    }
    return list
        .map((e) => ExerciseModel(
              id: e.id,
              name: e.displayName,
              bodyPart: e.bodyPart,
              equipment: e.equipment,
              gifUrl: e.gifUrl.contains('/search') ? '' : e.gifUrl,
              target: e.target,
              secondaryMuscles: e.secondaryMuscles,
              instructions: e.displayInstructions,
            ))
        .toList();
  }

  Future<void> _initData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Fetch body parts for the filter chips
      final parts = await ExerciseApiService.fetchBodyPartList();

      // Fetch initial exercises (all)
      final exercises = await ExerciseApiService.fetchExercises(limit: 50);

      if (mounted) {
        setState(() {
          _bodyParts = ['all', ...parts];
          _exercises = exercises;
          _isLoading = false;
        });
      }
    } catch (_) {
      // Fallback mulus ke database latihan lokal agar direktori tetap berfungsi 100%
      final localParts = LocalExerciseDatabase.all
          .map((e) => e.bodyPart)
          .toSet()
          .toList()
        ..sort();
      if (mounted) {
        setState(() {
          _bodyParts = ['all', ...localParts];
          _exercises = _localExercisesFallback();
          _errorMessage = null;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _filterByBodyPart(String part) async {
    setState(() {
      _selectedBodyPart = part;
      _isLoading = true;
      _errorMessage = null;
      _searchController.clear(); // Clear search when switching categories
    });

    try {
      List<ExerciseModel> results;
      if (part == 'all') {
        results = await ExerciseApiService.fetchExercises(limit: 50);
      } else {
        results =
            await ExerciseApiService.fetchExercisesByBodyPart(part, limit: 50);
      }

      if (mounted) {
        setState(() {
          _exercises = results;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _exercises = _localExercisesFallback(bodyPart: part);
          _errorMessage = null;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _searchExercises(String query) async {
    if (query.isEmpty) {
      _filterByBodyPart('all');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _selectedBodyPart = ''; // deselect category
    });

    try {
      final results = await ExerciseApiService.fetchExercisesByName(
          query.toLowerCase(),
          limit: 50);
      if (mounted) {
        setState(() {
          _exercises = results;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _exercises = _localExercisesFallback(query: query);
          _errorMessage = null;
          _isLoading = false;
        });
      }
    }
  }

  void _showExerciseDetail(ExerciseModel exercise) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final _ = ctx.isEn;
        return SafeArea(
          top: false,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.85,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      exercise.name.toUpperCase(),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurface,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
                    onPressed: () => Navigator.pop(ctx),
                  )
                ],
              ),
              const SizedBox(height: 16),

              // GIF Image
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: exercise.gifUrl.isNotEmpty
                      ? Image.network(
                          exercise.gifUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (_, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                                child: CircularProgressIndicator());
                          },
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(
                              Icons.fitness_center_rounded,
                              size: 64,
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                        )
                      : Center(
                          child: Icon(
                            Icons.fitness_center_rounded,
                            size: 64,
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.45),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),

              // Chips (Target, Body Part, Equipment)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    label: Text(exercise.displayBodyPart),
                    backgroundColor:
                        AppColors.primaryLight.withValues(alpha: 0.1),
                    labelStyle: const TextStyle(
                        color: AppColors.primaryLight,
                        fontWeight: FontWeight.bold),
                    side: BorderSide.none,
                  ),
                  Chip(
                    label: Text(exercise.displayTarget),
                    backgroundColor: Colors.orange.withValues(alpha: 0.1),
                    labelStyle: const TextStyle(
                        color: Colors.orange, fontWeight: FontWeight.bold),
                    side: BorderSide.none,
                  ),
                  Chip(
                    label: Text(exercise.displayEquipment),
                    backgroundColor: Colors.purple.withValues(alpha: 0.1),
                    labelStyle: const TextStyle(
                        color: Colors.purple, fontWeight: FontWeight.bold),
                    side: BorderSide.none,
                  ),
                ],
              ),

              const SizedBox(height: 24),
              const TrText(
                'INSTRUKSI',
                enText: 'INSTRUCTIONS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 12),

              Expanded(
                child: ListView.separated(
                  itemCount: exercise.instructions.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontSize: 16,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            exercise.instructions[i],
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 16,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final _ = context.isEn;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: TrText(
          'Kamus Latihan',
          enText: 'Exercise Directory',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
            fontSize: 21,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: context.trPair('Cari latihan...', 'Search exercises...'),
                prefixIcon: Icon(Icons.search, color: theme.hintColor),
                suffixIcon: IconButton(
                  icon: Icon(Icons.clear, color: theme.hintColor),
                  onPressed: () {
                    _searchController.clear();
                    _filterByBodyPart('all');
                  },
                ),
                filled: true,
                fillColor: theme.colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onSubmitted: _searchExercises,
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ),

          // Filters
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _bodyParts.length,
              itemBuilder: (context, index) {
                final part = _bodyParts[index];
                final isSelected = _selectedBodyPart == part;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      ExerciseModel.localizeBodyPart(part).toUpperCase(),
                      style: TextStyle(
                        color: isSelected ? Colors.white : theme.hintColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary,
                    backgroundColor: theme.colorScheme.surface,
                    onSelected: (selected) {
                      if (selected) {
                        _filterByBodyPart(part);
                      }
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide.none,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Main Content Area
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                        color: theme.colorScheme.primary))
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: theme.colorScheme.error),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : _exercises.isEmpty
                        ? Center(
                            child: TrText(
                              'Tidak ada latihan ditemukan.',
                              enText: 'No exercises found.',
                              style: TextStyle(color: theme.hintColor),
                            ),
                          )
                        : GridView.builder(
                            padding: EdgeInsets.fromLTRB(
                              20,
                              16,
                              20,
                              MediaQuery.paddingOf(context).bottom + 24,
                            ),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio:
                                  MediaQuery.sizeOf(context).width < 360
                                      ? 0.66
                                      : 0.72,
                            ),
                            itemCount: _exercises.length,
                            itemBuilder: (context, index) {
                              final ex = _exercises[index];
                              return ExerciseCard(
                                exercise: ex,
                                onTap: () => _showExerciseDetail(ex),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
