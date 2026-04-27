import 'package:flutter/material.dart';
import '../../../data/models/movie_model.dart';

class MovieFormDialog extends StatefulWidget {
  final MovieModel? movie;
  const MovieFormDialog({super.key, this.movie});

  @override
  State<MovieFormDialog> createState() => _MovieFormDialogState();
}

class _MovieFormDialogState extends State<MovieFormDialog> {
  late TextEditingController _titleCtrl;
  late TextEditingController _genreCtrl;
  late TextEditingController _durationCtrl;
  late TextEditingController _ratingCtrl;
  late TextEditingController _synopsisCtrl;
  late TextEditingController _posterUrlCtrl;
  bool _isNowPlaying = true;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.movie?.title ?? '');
    _genreCtrl = TextEditingController(text: widget.movie?.genre ?? '');
    _durationCtrl = TextEditingController(text: widget.movie?.duration ?? '');
    _ratingCtrl = TextEditingController(text: widget.movie?.rating.toString() ?? '');
    _synopsisCtrl = TextEditingController(text: widget.movie?.synopsis ?? '');
    _posterUrlCtrl = TextEditingController(text: widget.movie?.posterUrl ?? '');
    _isNowPlaying = widget.movie?.isNowPlaying ?? true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.movie == null ? 'Add Movie' : 'Edit Movie'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
            TextField(controller: _genreCtrl, decoration: const InputDecoration(labelText: 'Genre')),
            TextField(controller: _durationCtrl, decoration: const InputDecoration(labelText: 'Duration (e.g., 120 min)'), keyboardType: TextInputType.number),
            TextField(controller: _ratingCtrl, decoration: const InputDecoration(labelText: 'Rating (0.0 - 10.0)'), keyboardType: TextInputType.number),
            TextField(controller: _synopsisCtrl, decoration: const InputDecoration(labelText: 'Synopsis'), maxLines: 3),
            TextField(controller: _posterUrlCtrl, decoration: const InputDecoration(labelText: 'Poster URL')),
            SwitchListTile(
              title: const Text('Is Now Playing'),
              value: _isNowPlaying,
              onChanged: (val) => setState(() => _isNowPlaying = val),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final movie = MovieModel(
              id: widget.movie?.id ?? '',
              title: _titleCtrl.text,
              genre: _genreCtrl.text,
              duration: _durationCtrl.text,
              rating: double.tryParse(_ratingCtrl.text) ?? 0.0,
              synopsis: _synopsisCtrl.text,
              posterUrl: _posterUrlCtrl.text,
              isNowPlaying: _isNowPlaying,
            );
            Navigator.pop(context, movie);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
