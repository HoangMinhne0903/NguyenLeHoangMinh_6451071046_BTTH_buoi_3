import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'file_picker_service.dart';
import 'profile_store.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.store, this.resumePickerService});

  final ProfileStore? store;
  final ResumePickerService? resumePickerService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'UI Profile',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.pageBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          surface: Colors.white,
        ),
        fontFamily: 'Roboto',
      ),
      home: ProfileScreen(
        store: store ?? SqliteProfileStore.instance,
        resumePickerService:
            resumePickerService ?? const SystemResumePickerService(),
      ),
    );
  }
}

class AppColors {
  static const Color primary = Color(0xFF301060);
  static const Color accent = Color(0xFFFF9228);
  static const Color pageBackground = Color(0xFFEAEAEA);
  static const Color line = Color(0xFFF0EDF7);
  static const Color text = Color(0xFF1F1449);
  static const Color mutedText = Color(0xFF8C88A6);
  static const Color chipBackground = Color(0xFFF3F1F8);
  static const Color tileBackground = Color(0xFFFFFEFF);
  static const Color actionBackground = Color(0xFFFFF1E4);
  static const Color danger = Color(0xFFFF6B6B);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.resumePickerService,
  });

  final ProfileStore store;
  final ResumePickerService resumePickerService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Set<String> _expandedSections = <String>{};
  ProfileData? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await widget.store.loadProfile();
    if (!mounted) {
      return;
    }

    setState(() {
      _profile = profile;
      _isLoading = false;
    });
  }

  Future<void> _saveProfile(ProfileData data) async {
    setState(() {
      _profile = data;
    });
    await widget.store.saveProfile(data);
  }

  void _toggleSection(String id) {
    setState(() {
      if (_expandedSections.contains(id)) {
        _expandedSections.remove(id);
      } else {
        _expandedSections.add(id);
      }
    });
  }

  Future<void> _editAboutMe() async {
    final profile = _profile;
    if (profile == null) {
      return;
    }

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _AboutEditorSheet(initialValue: profile.aboutMe);
      },
    );

    if (!mounted || result == null) {
      return;
    }

    await _saveProfile(profile.copyWith(aboutMe: result));
  }

  Future<void> _editDetailSection({
    required DetailSectionData initialValue,
    required String title,
    required String firstLabel,
    required String secondLabel,
    required String thirdLabel,
    required Future<void> Function(DetailSectionData data) onSaved,
  }) async {
    final result = await showModalBottomSheet<DetailSectionData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _DetailEditorSheet(
          title: title,
          firstLabel: firstLabel,
          secondLabel: secondLabel,
          thirdLabel: thirdLabel,
          initialValue: initialValue,
        );
      },
    );

    if (!mounted || result == null) {
      return;
    }

    await onSaved(result);
  }

  Future<void> _editTagSection({
    required String title,
    required List<String> initialTags,
    required Future<void> Function(List<String> tags) onSaved,
  }) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _TagEditorSheet(title: title, initialTags: initialTags);
      },
    );

    if (!mounted || result == null) {
      return;
    }

    await onSaved(result);
  }

  Future<void> _upsertAppreciation({int? index}) async {
    final profile = _profile;
    if (profile == null) {
      return;
    }

    final initialValue = index == null
        ? const DetailSectionData(title: '', subtitle: '', meta: '')
        : profile.appreciations[index];

    final result = await showModalBottomSheet<DetailSectionData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _DetailEditorSheet(
          title: index == null ? 'Add Appreciation' : 'Edit Appreciation',
          firstLabel: 'Award',
          secondLabel: 'Organization',
          thirdLabel: 'Year',
          initialValue: initialValue,
        );
      },
    );

    if (!mounted || result == null) {
      return;
    }

    final items = List<DetailSectionData>.from(profile.appreciations);
    if (index == null) {
      items.add(result);
    } else {
      items[index] = result;
    }
    await _saveProfile(profile.copyWith(appreciations: items));
  }

  Future<void> _deleteAppreciation(int index) async {
    final profile = _profile;
    if (profile == null) {
      return;
    }

    final items = List<DetailSectionData>.from(profile.appreciations)
      ..removeAt(index);
    await _saveProfile(profile.copyWith(appreciations: items));
  }

  Future<void> _addResume() async {
    final profile = _profile;
    if (profile == null) {
      return;
    }

    final picked = await widget.resumePickerService.pickResumeFile();
    if (!mounted || picked == null) {
      return;
    }

    final resumes = List<ResumeFileData>.from(profile.resumes)..add(picked);
    await _saveProfile(profile.copyWith(resumes: resumes));
  }

  Future<void> _deleteResume(int index) async {
    final profile = _profile;
    if (profile == null) {
      return;
    }

    final resumes = List<ResumeFileData>.from(profile.resumes)..removeAt(index);
    await _saveProfile(profile.copyWith(resumes: resumes));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const _BottomNavigation(),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                ),
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _ProfileBody(
                        profile: _profile!,
                        expandedSections: _expandedSections,
                        onToggleSection: _toggleSection,
                        onEditAboutMe: _editAboutMe,
                        onEditWork: () {
                          return _editDetailSection(
                            title: 'Edit Work',
                            firstLabel: 'Position',
                            secondLabel: 'Company',
                            thirdLabel: 'Period',
                            initialValue: _profile!.work,
                            onSaved: (data) {
                              return _saveProfile(
                                _profile!.copyWith(work: data),
                              );
                            },
                          );
                        },
                        onEditEducation: () {
                          return _editDetailSection(
                            title: 'Edit Education',
                            firstLabel: 'Major',
                            secondLabel: 'School',
                            thirdLabel: 'Period',
                            initialValue: _profile!.education,
                            onSaved: (data) {
                              return _saveProfile(
                                _profile!.copyWith(education: data),
                              );
                            },
                          );
                        },
                        onEditSkills: () {
                          return _editTagSection(
                            title: 'Add Skill',
                            initialTags: _profile!.skills,
                            onSaved: (tags) {
                              return _saveProfile(
                                _profile!.copyWith(skills: tags),
                              );
                            },
                          );
                        },
                        onEditLanguages: () {
                          return _editTagSection(
                            title: 'Add Language',
                            initialTags: _profile!.languages,
                            onSaved: (tags) {
                              return _saveProfile(
                                _profile!.copyWith(languages: tags),
                              );
                            },
                          );
                        },
                        onAddAppreciation: _upsertAppreciation,
                        onEditAppreciation: (index) {
                          return _upsertAppreciation(index: index);
                        },
                        onDeleteAppreciation: _deleteAppreciation,
                        onAddResume: _addResume,
                        onDeleteResume: _deleteResume,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.profile,
    required this.expandedSections,
    required this.onToggleSection,
    required this.onEditAboutMe,
    required this.onEditWork,
    required this.onEditEducation,
    required this.onEditSkills,
    required this.onEditLanguages,
    required this.onAddAppreciation,
    required this.onEditAppreciation,
    required this.onDeleteAppreciation,
    required this.onAddResume,
    required this.onDeleteResume,
  });

  final ProfileData profile;
  final Set<String> expandedSections;
  final void Function(String id) onToggleSection;
  final Future<void> Function() onEditAboutMe;
  final Future<void> Function() onEditWork;
  final Future<void> Function() onEditEducation;
  final Future<void> Function() onEditSkills;
  final Future<void> Function() onEditLanguages;
  final Future<void> Function() onAddAppreciation;
  final Future<void> Function(int index) onEditAppreciation;
  final Future<void> Function(int index) onDeleteAppreciation;
  final Future<void> Function() onAddResume;
  final Future<void> Function(int index) onDeleteResume;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        children: [
          const _ProfileHeader(),
          const SizedBox(height: 20),
          _ExpandableSection(
            sectionId: 'about',
            title: 'About me',
            iconAsset: 'assets/icons/aboutme.svg',
            expanded: expandedSections.contains('about'),
            onTap: () => onToggleSection('about'),
            expandedActions: [
              _HeaderActionButton(
                icon: Icons.edit_outlined,
                color: AppColors.accent,
                onTap: onEditAboutMe,
              ),
            ],
            child: _AboutMeContent(text: profile.aboutMe),
          ),
          const SizedBox(height: 12),
          _ExpandableSection(
            sectionId: 'work',
            title: 'Work experience',
            iconAsset: 'assets/icons/workexp.svg',
            expanded: expandedSections.contains('work'),
            onTap: () => onToggleSection('work'),
            expandedActions: [
              _HeaderActionButton(
                icon: Icons.edit_outlined,
                color: AppColors.accent,
                onTap: onEditWork,
              ),
            ],
            child: _DetailBlock(data: profile.work),
          ),
          const SizedBox(height: 12),
          _ExpandableSection(
            sectionId: 'education',
            title: 'Education',
            iconAsset: 'assets/icons/education.svg',
            expanded: expandedSections.contains('education'),
            onTap: () => onToggleSection('education'),
            expandedActions: [
              _HeaderActionButton(
                icon: Icons.edit_outlined,
                color: AppColors.accent,
                onTap: onEditEducation,
              ),
            ],
            child: _DetailBlock(data: profile.education),
          ),
          const SizedBox(height: 12),
          _ExpandableSection(
            sectionId: 'skill',
            title: 'Skill',
            iconAsset: 'assets/icons/skill.svg',
            expanded: expandedSections.contains('skill'),
            onTap: () => onToggleSection('skill'),
            expandedActions: [
              _HeaderActionButton(
                icon: Icons.edit_outlined,
                color: AppColors.accent,
                onTap: onEditSkills,
              ),
            ],
            child: _TagContent(tags: profile.skills),
          ),
          const SizedBox(height: 12),
          _ExpandableSection(
            sectionId: 'language',
            title: 'Language',
            iconAsset: 'assets/icons/language.svg',
            expanded: expandedSections.contains('language'),
            onTap: () => onToggleSection('language'),
            expandedActions: [
              _HeaderActionButton(
                icon: Icons.edit_outlined,
                color: AppColors.accent,
                onTap: onEditLanguages,
              ),
            ],
            child: _TagContent(tags: profile.languages),
          ),
          const SizedBox(height: 12),
          _ExpandableSection(
            sectionId: 'appreciation',
            title: 'Appreciation',
            iconAsset: 'assets/icons/appreciation.svg',
            expanded: expandedSections.contains('appreciation'),
            onTap: () => onToggleSection('appreciation'),
            expandedActions: [
              _HeaderActionButton(
                actionKey: 'add-appreciation',
                icon: Icons.add_rounded,
                color: AppColors.accent,
                filled: true,
                onTap: onAddAppreciation,
              ),
            ],
            child: _AppreciationList(
              items: profile.appreciations,
              onEdit: onEditAppreciation,
              onDelete: onDeleteAppreciation,
            ),
          ),
          const SizedBox(height: 12),
          _ExpandableSection(
            sectionId: 'resume',
            title: 'Resume',
            iconAsset: null,
            expanded: expandedSections.contains('resume'),
            onTap: () => onToggleSection('resume'),
            expandedActions: [
              _HeaderActionButton(
                actionKey: 'add-resume',
                icon: Icons.add_rounded,
                color: AppColors.accent,
                filled: true,
                onTap: onAddResume,
              ),
            ],
            child: _ResumeList(
              items: profile.resumes,
              onDelete: onDeleteResume,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 2),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {},
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const Expanded(
                child: Text(
                  'Profile',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 20),
            ],
          ),
          const SizedBox(height: 26),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/images/logo.png',
              width: 106,
              height: 106,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Nguyễn Lê Hoàng Minh',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '6451071046@st.utc2.edu.vn',
            style: TextStyle(
              color: AppColors.mutedText,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.sectionId,
    required this.title,
    required this.iconAsset,
    required this.expanded,
    required this.onTap,
    required this.child,
    this.expandedActions = const [],
  });

  final String title;
  final String sectionId;
  final String? iconAsset;
  final bool expanded;
  final VoidCallback onTap;
  final Widget child;
  final List<Widget> expandedActions;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('section-$sectionId'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.tileBackground,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A301060),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (iconAsset != null)
                    SvgPicture.asset(iconAsset!, width: 22, height: 22)
                  else
                    const Icon(
                      Icons.description_outlined,
                      size: 22,
                      color: AppColors.accent,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!expanded) const _PlusActionButton(),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: expanded
                    ? Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Divider(height: 1, color: AppColors.line),
                            if (expandedActions.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: expandedActions
                                    .map(
                                      (item) => Padding(
                                        padding: const EdgeInsets.only(left: 8),
                                        child: item,
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 8),
                            ],
                            child,
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    this.actionKey,
    required this.icon,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  final String? actionKey;
  final IconData icon;
  final Color color;
  final Future<void> Function() onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: actionKey == null ? null : Key(actionKey!),
      onTap: () async {
        await onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: filled ? AppColors.actionBackground : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

class _PlusActionButton extends StatelessWidget {
  const _PlusActionButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: const BoxDecoration(
        color: AppColors.actionBackground,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.add_rounded, color: AppColors.accent, size: 20),
    );
  }
}

class _AboutMeContent extends StatelessWidget {
  const _AboutMeContent({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.mutedText,
        fontSize: 14,
        height: 1.6,
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({required this.data});

  final DetailSectionData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.title,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          data.subtitle,
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          data.meta,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5),
        ),
      ],
    );
  }
}

class _TagContent extends StatelessWidget {
  const _TagContent({required this.tags});

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags.map((tag) => _TagChip(label: tag)).toList(),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.chipBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.mutedText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AppreciationList extends StatelessWidget {
  const _AppreciationList({
    required this.items,
    required this.onEdit,
    required this.onDelete,
  });

  final List<DetailSectionData> items;
  final Future<void> Function(int index) onEdit;
  final Future<void> Function(int index) onDelete;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text(
        'Chưa có bằng cấp hoặc chứng từ.',
        style: TextStyle(color: AppColors.mutedText, fontSize: 13),
      );
    }

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];
        return Padding(
          padding: EdgeInsets.only(bottom: index == items.length - 1 ? 0 : 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.chipBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _MiniIconButton(
                      buttonKey: 'edit-appreciation-$index',
                      icon: Icons.edit_outlined,
                      color: AppColors.accent,
                      onTap: () => onEdit(index),
                    ),
                    const SizedBox(width: 6),
                    _MiniIconButton(
                      buttonKey: 'delete-appreciation-$index',
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.danger,
                      onTap: () => onDelete(index),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.meta,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _ResumeList extends StatelessWidget {
  const _ResumeList({required this.items, required this.onDelete});

  final List<ResumeFileData> items;
  final Future<void> Function(int index) onDelete;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text(
        'Chưa có file resume hoặc chứng từ.',
        style: TextStyle(color: AppColors.mutedText, fontSize: 13),
      );
    }

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];
        return Padding(
          padding: EdgeInsets.only(bottom: index == items.length - 1 ? 0 : 10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.chipBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF4D67),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fileName,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatResumeMeta(item),
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _MiniIconButton(
                  buttonKey: 'delete-resume-$index',
                  icon: Icons.delete_outline_rounded,
                  color: AppColors.danger,
                  onTap: () => onDelete(index),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  String _formatResumeMeta(ResumeFileData item) {
    final sizeKb = (item.sizeBytes / 1024).toStringAsFixed(
      item.sizeBytes < 10240 ? 0 : 1,
    );
    final date = DateTime.tryParse(item.addedAtIso);
    final dateLabel = date == null
        ? item.addedAtIso
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    return '$sizeKb KB - $dateLabel';
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    this.buttonKey,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String? buttonKey;
  final IconData icon;
  final Color color;
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: buttonKey == null ? null : Key(buttonKey!),
      onTap: () async {
        await onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: Icon(icon, size: 18, color: color),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: const [
          _NavItem(icon: Icons.home_outlined, active: false),
          _NavItem(icon: Icons.person_outline_rounded, active: true),
          _CenterNavButton(),
          _NavItem(icon: Icons.chat_bubble_outline_rounded, active: false),
          _NavItem(icon: Icons.bookmark_border_rounded, active: false),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.active});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      size: 22,
      color: active ? AppColors.accent : const Color(0xFFB8B4C8),
    );
  }
}

class _CenterNavButton extends StatelessWidget {
  const _CenterNavButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
    );
  }
}

class _EditorSheetFrame extends StatelessWidget {
  const _EditorSheetFrame({
    required this.title,
    required this.child,
    required this.onSave,
    required this.onClose,
  });

  final String title;
  final Widget child;
  final VoidCallback onSave;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              child,
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: onSave,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('SAVE'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onClose,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('CLOSE'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutEditorSheet extends StatefulWidget {
  const _AboutEditorSheet({required this.initialValue});

  final String initialValue;

  @override
  State<_AboutEditorSheet> createState() => _AboutEditorSheetState();
}

class _AboutEditorSheetState extends State<_AboutEditorSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _EditorSheetFrame(
      title: 'About me',
      onSave: () {
        Navigator.of(context).pop(_controller.text.trim());
      },
      onClose: () {
        Navigator.of(context).pop();
      },
      child: TextField(
        controller: _controller,
        maxLines: 7,
        minLines: 7,
        decoration: InputDecoration(
          hintText: 'Tell me about you.',
          filled: true,
          fillColor: AppColors.chipBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _DetailEditorSheet extends StatefulWidget {
  const _DetailEditorSheet({
    required this.title,
    required this.firstLabel,
    required this.secondLabel,
    required this.thirdLabel,
    required this.initialValue,
  });

  final String title;
  final String firstLabel;
  final String secondLabel;
  final String thirdLabel;
  final DetailSectionData initialValue;

  @override
  State<_DetailEditorSheet> createState() => _DetailEditorSheetState();
}

class _DetailEditorSheetState extends State<_DetailEditorSheet> {
  late final TextEditingController _firstController;
  late final TextEditingController _secondController;
  late final TextEditingController _thirdController;

  @override
  void initState() {
    super.initState();
    _firstController = TextEditingController(text: widget.initialValue.title);
    _secondController = TextEditingController(
      text: widget.initialValue.subtitle,
    );
    _thirdController = TextEditingController(text: widget.initialValue.meta);
  }

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    _thirdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _EditorSheetFrame(
      title: widget.title,
      onSave: () {
        Navigator.of(context).pop(
          DetailSectionData(
            title: _firstController.text.trim(),
            subtitle: _secondController.text.trim(),
            meta: _thirdController.text.trim(),
          ),
        );
      },
      onClose: () {
        Navigator.of(context).pop();
      },
      child: Column(
        children: [
          _EditorTextField(
            controller: _firstController,
            label: widget.firstLabel,
          ),
          const SizedBox(height: 10),
          _EditorTextField(
            controller: _secondController,
            label: widget.secondLabel,
          ),
          const SizedBox(height: 10),
          _EditorTextField(
            controller: _thirdController,
            label: widget.thirdLabel,
          ),
        ],
      ),
    );
  }
}

class _TagEditorSheet extends StatefulWidget {
  const _TagEditorSheet({required this.title, required this.initialTags});

  final String title;
  final List<String> initialTags;

  @override
  State<_TagEditorSheet> createState() => _TagEditorSheetState();
}

class _TagEditorSheetState extends State<_TagEditorSheet> {
  late final TextEditingController _controller;
  late List<String> _tags;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _tags = List<String>.from(widget.initialTags);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addTag() {
    final value = _controller.text.trim();
    if (value.isEmpty || _tags.contains(value)) {
      _controller.clear();
      return;
    }

    setState(() {
      _tags.add(value);
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return _EditorSheetFrame(
      title: widget.title,
      onSave: () {
        Navigator.of(context).pop(_tags);
      },
      onClose: () {
        Navigator.of(context).pop();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tags
                .map(
                  (tag) => _EditableTagChip(
                    label: tag,
                    onRemoved: () {
                      setState(() {
                        _tags.remove(tag);
                      });
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _EditorTextField(
                  controller: _controller,
                  label: 'Add item',
                  onSubmitted: (_) => _addTag(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _addTag,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(56, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditorTextField extends StatelessWidget {
  const _EditorTextField({
    required this.controller,
    required this.label,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.chipBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _EditableTagChip extends StatelessWidget {
  const _EditableTagChip({required this.label, required this.onRemoved});

  final String label;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final isHighlighted = label == 'Responsibility';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isHighlighted ? AppColors.accent : AppColors.chipBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isHighlighted ? Colors.white : AppColors.mutedText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemoved,
            child: Icon(
              Icons.close_rounded,
              size: 14,
              color: isHighlighted ? Colors.white : AppColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}
