import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

/// The Profile tab: who is signed in, and signing out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return Column(
      children: [
        const AppHeader(title: 'Profile'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
            children: [
              Obx(() {
                final user = auth.user.value;
                final joined = user?.metadata.creationTime;
                return GlowCard(
                  glow: AppColors.primary,
                  secondGlow: AppColors.income,
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.person_rounded,
                          size: 30,
                          color: AppColors.onPrimary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.email ?? 'Signed in',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.headlineSm(),
                            ),
                            if (joined != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Member since '
                                '${DateFormat('dd MMM yyyy').format(joined)}',
                                style: AppText.bodySm(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              SurfaceCard(
                onTap: auth.logout,
                child: Row(
                  children: [
                    const IconTile(
                      Icons.logout_rounded,
                      color: AppColors.expense,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Sign out', style: AppText.labelLg())),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
