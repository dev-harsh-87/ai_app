import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_state.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _navigateAfterDelay();
  }

  void _navigateAfterDelay() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        final authState = context.read<AuthBloc>().state;
        if (authState is AuthAuthenticated) {
          context.go('/home');
        } else {
          context.go('/login');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          Future.delayed(const Duration(seconds: 3), () {
            if (mounted) {
              if (state is AuthAuthenticated) {
                context.go('/home');
              } else if (state is AuthUnauthenticated) {
                context.go('/login');
              }
            }
          });
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withOpacity(0.8),
                Theme.of(context).colorScheme.secondary,
              ],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                _buildBackgroundCircles(),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLogo(),
                      SizedBox(height: 32.h),
                      _buildAppTitle(),
                      SizedBox(height: 50.h),
                      // _buildLoadingIndicator(),
                    ],
                  ),
                ),
                _buildVersionInfo(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackgroundCircles() {
    return Stack(
      children: [
        Positioned(
          top: -100.h,
          right: -100.w,
          child: _circle(300.w, 0.08),
        ),
        Positioned(
          top: 100.h,
          left: -80.w,
          child: _circle(200.w, 0.05),
        ),
        Positioned(
          bottom: -150.h,
          left: -50.w,
          child: _circle(350.w, 0.06),
        ),
        Positioned(
          bottom: 100.h,
          right: -60.w,
          child: _circle(180.w, 0.04),
        ),
      ],
    );
  }

  Widget _circle(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(opacity),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 120.w,
      height: 120.w,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 40.r,
            offset: Offset(0, 20.h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28.r),
        child: Image.asset(
          'assets/images/splash_bg.png',
          width: 120.w,
          height: 120.w,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                ),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 60.sp,
                color: Colors.white,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAppTitle() {
    return Column(
      children: [
        Text(
          'Expense Tracker',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 30.sp,
            letterSpacing: -0.5,
            shadows: [
              Shadow(
                color: Colors.black.withOpacity(0.2),
                offset: Offset(0, 2.h),
                blurRadius: 8.r,
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 16.w,
            vertical: 6.h,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1.w,
            ),
          ),
          child: Text(
            'Track • Analyze • Save',
            style: TextStyle(
              color: Colors.white.withOpacity(0.95),
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVersionInfo() {
    return Positioned(
      bottom: 30.h,
      left: 0,
      right: 0,
      child: Center(
        child: Text(
          'Version 1.0.0',
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 11.sp,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

// class SplashPage extends StatefulWidget {
//   const SplashPage({super.key});
//
//   @override
//   State<SplashPage> createState() => _SplashPageState();
// }
//
// class _SplashPageState extends State<SplashPage> {
//   @override
//   void initState() {
//     super.initState();
//     _navigateAfterDelay();
//   }
//
//   void _navigateAfterDelay() {
//     Future.delayed(const Duration(seconds: 3), () {
//       if (mounted) {
//         final authState = context.read<AuthBloc>().state;
//         if (authState is AuthAuthenticated) {
//           context.go('/home');
//         } else {
//           context.go('/login');
//         }
//       }
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: BlocListener<AuthBloc, AuthState>(
//         listener: (context, state) {
//           Future.delayed(const Duration(seconds: 3), () {
//             if (mounted) {
//               if (state is AuthAuthenticated) {
//                 context.go('/home');
//               } else if (state is AuthUnauthenticated) {
//                 context.go('/login');
//               }
//             }
//           });
//         },
//         child: Container(
//           width: double.infinity,
//           height: double.infinity,
//           decoration: BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 Theme.of(context).colorScheme.primary,
//                 Theme.of(context).colorScheme.primary.withOpacity(0.8),
//                 Theme.of(context).colorScheme.secondary,
//               ],
//             ),
//           ),
//           child: SafeArea(
//             child: Stack(
//               children: [
//                 // Background circles
//                 _buildBackgroundCircles(),
//
//                 // Main content
//                 Center(
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       // Logo
//                       _buildLogo(),
//
//                       const SizedBox(height: 32),
//
//                       // App Title
//                       _buildAppTitle(),
//
//                       const SizedBox(height: 50),
//
//                       // Loading Indicator
//                       //_buildLoadingIndicator(),
//                     ],
//                   ),
//                 ),
//
//                 // Version info at bottom
//                 _buildVersionInfo(),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildBackgroundCircles() {
//     return Stack(
//       children: [
//         Positioned(
//           top: -100,
//           right: -100,
//           child: Container(
//             width: 300,
//             height: 300,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: Colors.white.withOpacity(0.08),
//             ),
//           ),
//         ),
//         Positioned(
//           top: 100,
//           left: -80,
//           child: Container(
//             width: 200,
//             height: 200,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: Colors.white.withOpacity(0.05),
//             ),
//           ),
//         ),
//         Positioned(
//           bottom: -150,
//           left: -50,
//           child: Container(
//             width: 350,
//             height: 350,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: Colors.white.withOpacity(0.06),
//             ),
//           ),
//         ),
//         Positioned(
//           bottom: 100,
//           right: -60,
//           child: Container(
//             width: 180,
//             height: 180,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: Colors.white.withOpacity(0.04),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildLogo() {
//     return Container(
//       width: 120,
//       height: 120,
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(28),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.15),
//             blurRadius: 40,
//             offset: const Offset(0, 20),
//             spreadRadius: 0,
//           ),
//         ],
//       ),
//       child: ClipRRect(
//         borderRadius: BorderRadius.circular(28),
//         child: Image.asset(
//           'assets/images/splash_bg.png',
//           width: 120,
//           height: 120,
//           fit: BoxFit.cover,
//           errorBuilder: (context, error, stackTrace) {
//             return Container(
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(
//                   begin: Alignment.topLeft,
//                   end: Alignment.bottomRight,
//                   colors: [
//                     Theme.of(context).colorScheme.primary,
//                     Theme.of(context).colorScheme.secondary,
//                   ],
//                 ),
//               ),
//               child: const Icon(
//                 Icons.account_balance_wallet_rounded,
//                 size: 60,
//                 color: Colors.white,
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }
//
//   Widget _buildAppTitle() {
//     return Column(
//       children: [
//         Text(
//           'Expense Tracker',
//           style: TextStyle(
//             color: Colors.white,
//             fontWeight: FontWeight.w700,
//             fontSize: 30,
//             letterSpacing: -0.5,
//             shadows: [
//               Shadow(
//                 color: Colors.black.withOpacity(0.2),
//                 offset: const Offset(0, 2),
//                 blurRadius: 8,
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(height: 8),
//         Container(
//           padding: const EdgeInsets.symmetric(
//             horizontal: 16,
//             vertical: 6,
//           ),
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.15),
//             borderRadius: BorderRadius.circular(20),
//             border: Border.all(
//               color: Colors.white.withOpacity(0.2),
//               width: 1,
//             ),
//           ),
//           child: Text(
//             'Track • Analyze • Save',
//             style: TextStyle(
//               color: Colors.white.withOpacity(0.95),
//               fontSize: 13,
//               fontWeight: FontWeight.w500,
//               letterSpacing: 1.5,
//             ),
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildLoadingIndicator() {
//     return Column(
//       children: [
//         SizedBox(
//           width: 28,
//           height: 28,
//           child: CircularProgressIndicator(
//             strokeWidth: 2.5,
//             valueColor: AlwaysStoppedAnimation<Color>(
//               Colors.white.withOpacity(0.9),
//             ),
//           ),
//         ),
//         const SizedBox(height: 16),
//         Text(
//           'Initializing...',
//           style: TextStyle(
//             color: Colors.white.withOpacity(0.7),
//             fontSize: 13,
//             fontWeight: FontWeight.w400,
//             letterSpacing: 0.5,
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildVersionInfo() {
//     return Positioned(
//       bottom: 30,
//       left: 0,
//       right: 0,
//       child: Center(
//         child: Text(
//           'Version 1.0.0',
//           style: TextStyle(
//             color: Colors.white.withOpacity(0.5),
//             fontSize: 11,
//             fontWeight: FontWeight.w400,
//             letterSpacing: 0.5,
//           ),
//         ),
//       ),
//     );
//   }
// }
