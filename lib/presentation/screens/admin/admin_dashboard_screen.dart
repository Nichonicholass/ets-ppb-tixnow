import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/schedule_model.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/constants/app_constants.dart';
import 'movie_form_dialog.dart';
import 'schedule_form_dialog.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, AppConstants.routeHome);
            }
          },
        ),
      ),
      body: const MovieListAdmin(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final newMovie = await showDialog<MovieModel>(
            context: context,
            builder: (_) => const MovieFormDialog(),
          );
          if (newMovie != null) {
            await firestoreService.addMovie(newMovie);
            if (context.mounted) {
              SnackbarHelper.showSuccess(context, 'Movie added successfully');
            }
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class MovieListAdmin extends StatelessWidget {
  const MovieListAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    return StreamBuilder<List<MovieModel>>(
      // Using snapshots on movies collection to include all (not just now playing)
      stream: FirebaseFirestore.instance.collection('movies').snapshots()
        .map((snap) => snap.docs.map(MovieModel.fromFirestore).toList()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Center(child: Text('No movies found'));
        final movies = snapshot.data!;
        
        return ListView.builder(
          itemCount: movies.length,
          itemBuilder: (context, index) {
            final movie = movies[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ExpansionTile(
                title: Text(movie.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(movie.isNowPlaying ? 'Now Playing' : 'Not Playing'),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.network(
                    movie.posterUrl, 
                    width: 40, 
                    height: 60, 
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.movie, size: 40),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () async {
                        final updatedMovie = await showDialog<MovieModel>(
                          context: context,
                          builder: (_) => MovieFormDialog(movie: movie),
                        );
                        if (updatedMovie != null) {
                          await firestoreService.updateMovie(updatedMovie);
                          if (context.mounted) {
                            SnackbarHelper.showSuccess(context, 'Movie updated successfully');
                          }
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        await firestoreService.deleteMovie(movie.id);
                        if (context.mounted) {
                          SnackbarHelper.showSuccess(context, 'Movie deleted successfully');
                        }
                      },
                    ),
                    const Icon(Icons.expand_more),
                  ],
                ),
                children: [
                  SchedulesAdmin(movieId: movie.id),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class SchedulesAdmin extends StatefulWidget {
  final String movieId;
  const SchedulesAdmin({super.key, required this.movieId});

  @override
  State<SchedulesAdmin> createState() => _SchedulesAdminState();
}

class _SchedulesAdminState extends State<SchedulesAdmin> {
  final firestoreService = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ScheduleModel>>(
      future: firestoreService.getSchedules(widget.movieId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final schedules = snapshot.data ?? [];
        return Column(
          children: [
            if (schedules.isEmpty) 
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text('No schedules found.'),
              ),
            ...schedules.map((s) => ListTile(
              title: Text('${s.date} - ${s.time}'),
              subtitle: Text('${s.cinema} (Rp ${s.price})'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                    onPressed: () async {
                      final updated = await showDialog<ScheduleModel>(
                        context: context,
                        builder: (_) => ScheduleFormDialog(schedule: s, movieId: widget.movieId),
                      );
                      if (updated != null) {
                        await firestoreService.updateSchedule(updated);
                        if (context.mounted) {
                          SnackbarHelper.showSuccess(context, 'Schedule updated successfully');
                        }
                        setState(() {});
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                    onPressed: () async {
                      await firestoreService.deleteSchedule(s.id);
                      if (context.mounted) {
                        SnackbarHelper.showSuccess(context, 'Schedule deleted successfully');
                      }
                      setState(() {});
                    },
                  ),
                ],
              ),
            )),
            TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Schedule'),
              onPressed: () async {
                final newSchedule = await showDialog<ScheduleModel>(
                  context: context,
                  builder: (_) => ScheduleFormDialog(movieId: widget.movieId),
                );
                if (newSchedule != null) {
                  await firestoreService.addSchedule(newSchedule);
                  if (context.mounted) {
                    SnackbarHelper.showSuccess(context, 'Schedule added successfully');
                  }
                  setState(() {});
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}
