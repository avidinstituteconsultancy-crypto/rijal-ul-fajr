
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/quran_service.dart';

class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key});

  @override
  State<QuranReaderScreen> createState() =>
      _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  static const forest = Color(0xFF123C32);
  static const emerald = Color(0xFF16845B);
  static const cream = Color(0xFFFFF8E9);

  final _quran = QuranService();

  late final PageController _pageController;

  bool _loading = true;
  String? _error;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _initializeReader();
  }

  Future<void> _initializeReader() async {
    try {
      await _quran.initialize();

      final preferences = await SharedPreferences.getInstance();

      final savedPage = preferences.getInt(
        QuranService.savedPageKey,
      ) ?? 1;

      final page = savedPage.clamp(1, QuranService.pageCount);

      if (!mounted) return;

      setState(() {
        _currentPage = page;
        _loading = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pageController.hasClients) {
          _pageController.jumpToPage(page - 1);
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pageChanged(int index) async {
    final page = index + 1;

    setState(() => _currentPage = page);

    final preferences = await SharedPreferences.getInstance();

    await preferences.setInt(
      QuranService.savedPageKey,
      page,
    );
  }

  Future<void> _goToPage() async {
    final controller = TextEditingController(
      text: _currentPage.toString(),
    );

    final requested = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Go to Quran Page'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Page number',
            hintText: 'Enter 1 to 1445',
          ),
          onSubmitted: (value) {
            Navigator.pop(context, int.tryParse(value));
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(
                context,
                int.tryParse(controller.text),
              );
            },
            child: const Text('Go'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (requested == null || !mounted) return;

    if (requested < 1 || requested > QuranService.pageCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a page between 1 and 1445.'),
        ),
      );
      return;
    }

    _pageController.animateToPage(
      requested - 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Widget _readerBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: emerald),
            SizedBox(height: 18),
            Text('Preparing your Quran pages...'),
            SizedBox(height: 6),
            Text(
              'Loading the original 1,445-page Mushaf.',
              style: TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.menu_book,
                size: 55,
                color: forest,
              ),
              const SizedBox(height: 14),
              const Text(
                'Quran could not be opened.',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _loading = true;
                  });
                  _initializeReader();
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: forest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'PAGE $_currentPage / ${QuranService.pageCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _goToPage,
                icon: const Icon(Icons.search),
                label: const Text('Go to page'),
              ),
            ],
          ),
        ),

        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: QuranService.pageCount,
            onPageChanged: _pageChanged,
            itemBuilder: (context, index) {
              final bytes = _quran.pageBytes(index + 1);

              return Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 7,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 3,
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (context, error, stack) {
                      return const Center(
                        child: Text('Could not decode this Quran page.'),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 12,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _currentPage > 1
                    ? () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        )
                    : null,
                icon: const Icon(Icons.arrow_back_ios),
              ),
              const Text(
                'Swipe to turn pages',
                style: TextStyle(color: Colors.black54),
              ),
              IconButton(
                onPressed: _currentPage < QuranService.pageCount
                    ? () => _pageController.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                        )
                    : null,
                icon: const Icon(Icons.arrow_forward_ios),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _quran.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        title: const Text('Holy Quran'),
        actions: [
          IconButton(
            onPressed: _loading || _error != null ? null : _goToPage,
            tooltip: 'Find page',
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: SafeArea(
        child: _readerBody(),
      ),
    );
  }
}
