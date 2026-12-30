import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/rooftop_background.dart';
import '../../core/widgets/setting_controls.dart';
import '../../data/app_settings.dart';

/// Profile screen: feather wallet, personal bests, lifetime stats and the
/// cosmetics shop where feathers can be spent on crow skins and nest styles.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsScope.of(context);
    final daily = DailyChallenge.today();

    return Scaffold(
      body: RooftopBackground(
        scrim: ColoredBox(color: AppColors.alpha(AppColors.surface, 0.88)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              40,
              AppSpacing.pageMargin,
              24,
            ),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            AppIconButton(
                              key: const Key('profile-back-btn'),
                              icon: Icons.arrow_back,
                              semanticLabel: 'Back',
                              onPressed: () =>
                                  Navigator.of(context).maybePop(),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Profile',
                                  style: AppText.headlineLg.copyWith(
                                    color: AppColors.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Feather wallet.
                        SettingCard(
                          divider: false,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.alpha(
                                        AppColors.accent,
                                        0.16,
                                      ),
                                      border: Border.all(
                                        color: AppColors.alpha(
                                          AppColors.accent,
                                          0.65,
                                        ),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.emoji_nature_rounded,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${settings.feathers} feathers',
                                          key: const Key('profile-feathers'),
                                          style: AppText.titleMd.copyWith(
                                            color: AppColors.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Earn 1 feather per 10 points banked. Daily rounds pay +5.',
                                          style: AppText.labelSm.copyWith(
                                            color:
                                                AppColors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Personal bests.
                        SettingCard(
                          children: [
                            _SectionLabel(label: 'Personal Bests'),
                            _StatRow(
                              statKey: const Key('best-easy'),
                              label: 'Easy (Classic)',
                              value: '${settings.bestForDifficulty(Difficulty.easy)}',
                            ),
                            _StatRow(
                              statKey: const Key('best-normal'),
                              label: 'Normal (Classic)',
                              value: '${settings.bestForDifficulty(Difficulty.normal)}',
                            ),
                            _StatRow(
                              statKey: const Key('best-hard'),
                              label: 'Hard (Classic)',
                              value: '${settings.bestForDifficulty(Difficulty.hard)}',
                            ),
                            _StatRow(
                              statKey: const Key('best-marathon'),
                              label: 'Marathon',
                              value: '${settings.marathonBest}',
                            ),
                            _StatRow(
                              statKey: const Key('best-daily'),
                              label: 'Daily · ${daily.modifier.label}',
                              value: '${settings.todayDailyBest()}',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Lifetime stats.
                        SettingCard(
                          children: [
                            _SectionLabel(label: 'Lifetime Stats'),
                            _StatRow(
                              statKey: const Key('stat-rounds'),
                              label: 'Rounds played',
                              value: '${settings.roundsPlayed}',
                            ),
                            _StatRow(
                              statKey: const Key('stat-total-banked'),
                              label: 'Shinies banked',
                              value: '${settings.totalBanked}',
                            ),
                            _StatRow(
                              statKey: const Key('stat-total-shinies'),
                              label: 'Shinies collected',
                              value: '${settings.totalShinies}',
                            ),
                            _StatRow(
                              statKey: const Key('stat-best-streak-ever'),
                              label: 'Best bank streak',
                              value: '${settings.bestStreakEver}',
                            ),
                            _StatRow(
                              statKey: const Key('stat-total-dropped'),
                              label: 'Shinies dropped',
                              value: '${settings.totalDropped}',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Crow skins.
                        SettingCard(
                          children: [
                            _SectionLabel(label: 'Crow Skins'),
                            for (final skin in CrowSkin.values)
                              _CosmeticRow(
                                tileKey: Key('skin-${skin.name}'),
                                name: skin.label,
                                swatch: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: skin.body,
                                    border: Border.all(
                                      color: skin.outline,
                                      width: 2,
                                    ),
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: skin.wing,
                                      ),
                                    ),
                                  ),
                                ),
                                owned: settings.unlockedSkins.contains(skin),
                                equipped: settings.skin == skin,
                                price: skin.price,
                                canAfford: settings.feathers >= skin.price,
                                onAction: () {
                                  if (settings.unlockedSkins.contains(skin)) {
                                    settings.equipSkin(skin);
                                  } else if (settings.unlockSkin(skin)) {
                                    settings.equipSkin(skin);
                                  }
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Nest styles.
                        SettingCard(
                          children: [
                            _SectionLabel(label: 'Nest Styles'),
                            for (final style in NestStyle.values)
                              _CosmeticRow(
                                tileKey: Key('nest-${style.name}'),
                                name: style.label,
                                swatch: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.surface,
                                    border: Border.all(
                                      color: style.ring,
                                      width: 2,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.circle,
                                      size: 16,
                                      color: style.glow,
                                    ),
                                  ),
                                ),
                                owned: settings.unlockedNests.contains(style),
                                equipped: settings.nest == style,
                                price: style.price,
                                canAfford: settings.feathers >= style.price,
                                onAction: () {
                                  if (settings.unlockedNests.contains(style)) {
                                    settings.equipNest(style);
                                  } else if (settings.unlockNest(style)) {
                                    settings.equipNest(style);
                                  }
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Text(
        label,
        style: AppText.labelMd.copyWith(color: AppColors.secondary),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.statKey, required this.label, required this.value});

  final Key statKey;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: statKey,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.bodyMd.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            value,
            style: AppText.titleMd.copyWith(
              color: AppColors.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _CosmeticRow extends StatelessWidget {
  const _CosmeticRow({
    required this.tileKey,
    required this.name,
    required this.swatch,
    required this.owned,
    required this.equipped,
    required this.price,
    required this.canAfford,
    required this.onAction,
  });

  final Key tileKey;
  final String name;
  final Widget swatch;
  final bool owned;
  final bool equipped;
  final int price;
  final bool canAfford;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final bool showPrice = !equipped && !owned;
    final String actionLabel = equipped
        ? 'Equipped'
        : owned
        ? 'Equip'
        : '$price';
    final enabled = !equipped && (owned || canAfford);
    final actionColor = equipped
        ? AppColors.secondary
        : owned
        ? AppColors.primary
        : enabled
        ? AppColors.accent
        : AppColors.onSurfaceVariant;

    return InkWell(
      key: tileKey,
      onTap: enabled ? onAction : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              swatch,
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  name,
                  style: AppText.bodyMd.copyWith(color: AppColors.onSurface),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.48,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.alpha(
                        actionColor,
                        equipped || owned ? 0.18 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.alpha(actionColor, 0.65),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showPrice) ...[
                          Icon(
                            Icons.emoji_nature_rounded,
                            size: 12,
                            color: actionColor,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          actionLabel,
                          style: AppText.labelSm.copyWith(color: actionColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
