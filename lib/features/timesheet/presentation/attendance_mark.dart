import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/daily_timesheet/presentation/helpers/checkout_timesheet_helper.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/bloc.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/event.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/state.dart';
import 'package:xpertbiz/features/timesheet/data/model/checkIn_status_model.dart';

class CheckInOutWidget extends StatefulWidget {
  final VoidCallback? onStatusChanged;
  const CheckInOutWidget({super.key, this.onStatusChanged});

  @override
  State<CheckInOutWidget> createState() => _CheckInOutWidgetState();
}

class _CheckInOutWidgetState extends State<CheckInOutWidget> {
  final user = AuthLocalStorage.getUser();

  String get _currentDate => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    final currentState = context.read<CheckInBloc>().state;
    if (currentState is! CheckInLoaded) {
      context.read<CheckInBloc>().add(
            CheckInUserEvent(
              fromDate: _currentDate,
              toDate: _currentDate,
              employeeId: user?.employeeId ?? '',
            ),
          );
    }
  }

  List<CheckInStatusModel> _extractTodayRecords(CheckInLoaded? loadedState) {
    if (loadedState == null || loadedState.checkInStatus.dates.isEmpty) {
      return const [];
    }
    final todayKey = _currentDate;
    final matching = loadedState.checkInStatus.dates
        .where((d) => d.date == todayKey)
        .toList();
    final raw = <CheckInStatusModel>[];
    if (matching.isNotEmpty) {
      for (final d in matching) {
        raw.addAll(d.records);
      }
    } else {
      raw.addAll(loadedState.checkInStatus.dates.first.records);
    }
    raw.sort((a, b) => a.timeStamp.compareTo(b.timeStamp));
    return raw;
  }

  List<_TodayPunchSession> _buildSessions(List<CheckInStatusModel> records) {
    final sessions = <_TodayPunchSession>[];
    CheckInStatusModel? pendingIn;

    for (final r in records) {
      if (r.status) {
        if (pendingIn != null) {
          sessions.add(
            _TodayPunchSession(
              sessionIndex: sessions.length + 1,
              checkIn: pendingIn,
              checkOut: null,
            ),
          );
        }
        pendingIn = r;
      } else {
        if (pendingIn != null) {
          sessions.add(
            _TodayPunchSession(
              sessionIndex: sessions.length + 1,
              checkIn: pendingIn,
              checkOut: r,
            ),
          );
          pendingIn = null;
        } else {
          sessions.add(
            _TodayPunchSession(
              sessionIndex: sessions.length + 1,
              checkIn: null,
              checkOut: r,
            ),
          );
        }
      }
    }

    if (pendingIn != null) {
      sessions.add(
        _TodayPunchSession(
          sessionIndex: sessions.length + 1,
          checkIn: pendingIn,
          checkOut: null,
        ),
      );
    }

    return sessions;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CheckInBloc, CheckInUserState>(
      listener: (context, state) {
        if (state is CheckInError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        if (state is CheckInLoaded && state.isFromToggle) {
          widget.onStatusChanged?.call();
        }
      },
      builder: (context, state) {
        final CheckInLoaded? loadedState = state is CheckInLoaded
            ? state
            : state is CheckInLoading
                ? state.previousState
                : state is CheckInError
                    ? state.previousState
                    : null;

        final bool running = loadedState?.isCheckedIn ?? false;
        final int startTs = loadedState?.startTimestamp ?? 0;
        final int accumulatedMs = loadedState?.accumulatedDurationMs ?? 0;
        final bool isLoading = state is CheckInLoading;

        final records = _extractTodayRecords(loadedState);
        final sessions = _buildSessions(records);

        int firstInTs = 0;
        int lastOutTs = 0;
        for (final r in records) {
          if (r.status) {
            if (firstInTs == 0) firstInTs = r.timeStamp;
          } else {
            lastOutTs = r.timeStamp;
          }
        }

        return StreamBuilder<int>(
          stream: running ? _timerStream() : null,
          builder: (_, snap) {
            int totalMs = accumulatedMs;
            if (running && startTs > 0) {
              final nowTs = snap.data ?? DateTime.now().millisecondsSinceEpoch;
              final diff = nowTs - startTs;
              if (diff > 0) {
                totalMs += diff;
              }
            }
            final Duration elapsed = Duration(milliseconds: totalMs);

            return _CheckInCard(
              endTime: lastOutTs,
              elapsed: elapsed,
              isCheckedIn: running,
              startTimestamp: firstInTs > 0 ? firstInTs : startTs,
              sessions: sessions,
              isLoading: isLoading,
              onTap: () {
                if (isLoading) return;
                handleEmployeePunchAction(
                  context,
                  isCheckedIn: running,
                  onDirectToggle: () {
                    context.read<CheckInBloc>().add(ToggleCheckIn());
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _TodayPunchSession {
  final int sessionIndex;
  final CheckInStatusModel? checkIn;
  final CheckInStatusModel? checkOut;

  const _TodayPunchSession({
    required this.sessionIndex,
    this.checkIn,
    this.checkOut,
  });

  Duration? get duration {
    if (checkIn != null &&
        checkOut != null &&
        checkOut!.timeStamp >= checkIn!.timeStamp) {
      return Duration(milliseconds: checkOut!.timeStamp - checkIn!.timeStamp);
    }
    return null;
  }
}

Stream<int> _timerStream() async* {
  yield DateTime.now().millisecondsSinceEpoch;
  yield* Stream.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now().millisecondsSinceEpoch,
  );
}

class _CheckInCard extends StatelessWidget {
  final Duration elapsed;
  final bool isCheckedIn;
  final VoidCallback onTap;
  final int startTimestamp;
  final int endTime;
  final List<_TodayPunchSession> sessions;
  final bool isLoading;

  const _CheckInCard({
    required this.elapsed,
    required this.isCheckedIn,
    required this.onTap,
    required this.startTimestamp,
    required this.endTime,
    required this.sessions,
    this.isLoading = false,
  });

  String _format(Duration d) {
    String t(int n) => n.toString().padLeft(2, '0');
    return "${t(d.inHours)}:"
        "${t(d.inMinutes.remainder(60))}:"
        "${t(d.inSeconds.remainder(60))}";
  }

  String _formatShortDuration(Duration d) {
    if (d.inMinutes < 1) {
      return "${d.inSeconds}s";
    }
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return "${h}h ${m}m";
    return "${m}m";
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF2563EB);
    final bool hasPausedTime = !isCheckedIn && elapsed.inSeconds > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCheckedIn ? Colors.green.shade200 : Colors.grey.shade200,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            offset: const Offset(0, 4),
            color: Colors.black.withOpacity(0.04),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// HEADER
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.access_time_filled,
                    size: 18,
                    color: isCheckedIn ? Colors.green : Colors.grey.shade700,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    "Work Session Today",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              _StatusChip(isCheckedIn),
            ],
          ),

          const SizedBox(height: 12),

          /// TIMER DISPLAY
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _format(elapsed),
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: isCheckedIn || hasPausedTime
                      ? const Color(0xFF0F172A)
                      : Colors.grey.shade600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              if (isCheckedIn)
                Text(
                  "active",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade600,
                  ),
                )
              else if (hasPausedTime)
                Text(
                  "paused",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.amber.shade700,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          /// META INFO (First In / Last Out times)
          if (startTimestamp > 0 || endTime > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  if (startTimestamp > 0)
                    _MetaItem(
                      label: "First In",
                      value: formatStartTime(startTimestamp),
                    ),
                  const Spacer(),
                  if (endTime > 0)
                    _MetaItem(
                      label: "Last Out",
                      value: formatStartTime(endTime),
                    ),
                ],
              ),
            ),

          /// ALL TODAY'S CHECK-IN / CHECK-OUT RECORDS
          if (sessions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Today's Records (${sessions.length})",
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 140),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: sessions.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 10,
                        color: Color(0xFFE2E8F0),
                      ),
                      itemBuilder: (_, index) {
                        final s = sessions[index];
                        final inText = s.checkIn != null
                            ? formatStartTime(s.checkIn!.timeStamp)
                            : '--:--';
                        final outText = s.checkOut != null
                            ? formatStartTime(s.checkOut!.timeStamp)
                            : 'Active';
                        final dur = s.duration;
                        final durText =
                            dur != null ? _formatShortDuration(dur) : 'Running';

                        return Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEEF2FF),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '#${s.sessionIndex}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF4F46E5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.login_rounded,
                              size: 12,
                              color: Color(0xFF16A34A),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              inText,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 5),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 11,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            Icon(
                              Icons.logout_rounded,
                              size: 12,
                              color: s.checkOut != null
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF16A34A),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              outText,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: s.checkOut != null
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFF16A34A),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              durText,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: dur != null
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF16A34A),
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
          ],

          const SizedBox(height: 14),

          /// ACTION BUTTON
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : onTap,
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isCheckedIn ? Icons.logout_rounded : Icons.login_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
              label: Text(
                isLoading
                    ? 'Updating...'
                    : (isCheckedIn ? 'Check Out' : 'Check In'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isCheckedIn ? Colors.red.shade600 : primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool checkedIn;
  const _StatusChip(this.checkedIn);

  @override
  Widget build(BuildContext context) {
    final color = checkedIn ? Colors.green.shade700 : Colors.grey.shade600;
    final bg = checkedIn ? Colors.green.shade50 : Colors.grey.shade100;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: checkedIn ? Colors.green.shade200 : Colors.grey.shade300,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            checkedIn ? 'Checked In' : 'Checked Out',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

String formatStartTime(int ts) {
  if (ts <= 0) return "--:--";
  final dt = DateTime.fromMillisecondsSinceEpoch(ts);
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  return "$hour:$minute $period";
}

class _MetaItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetaItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}
