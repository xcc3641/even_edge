import 'package:even_edge/even_edge.dart';
import 'package:flutter/widgets.dart';

/// One kind of text a page may hold.
class Case {
  const Case(
    this.name,
    this.build, {
    this.align = TextAlign.start,
    this.direction = TextDirection.ltr,
    this.maxLines,
    this.scale = 1,
    this.height = 1.5,
    this.width,
    this.plain = false,
  });

  /// The same, for text in one style.
  Case.text(
    String name,
    String text, {
    TextAlign align = TextAlign.start,
    TextDirection direction = TextDirection.ltr,
    int? maxLines,
    double scale = 1,
    double height = 1.5,
    double? width,
    bool plain = false,
  }) : this(
         name,
         (_) => TextSpan(text: text),
         align: align,
         direction: direction,
         maxLines: maxLines,
         scale: scale,
         height: height,
         width: width,
         plain: plain,
       );

  final String name;
  final TextSpan Function(double size) build;
  final TextAlign align;
  final TextDirection direction;
  final int? maxLines;

  /// The system's text size.
  final double scale;
  final double height;

  /// Set where a case is about one width.
  final double? width;

  /// Whether this is left to Flutter.
  final bool plain;
}

const _italic = TextStyle(fontStyle: FontStyle.italic);
const _bold = TextStyle(fontWeight: FontWeight.bold);

/// Written for this example.
const _snow =
    'It had snowed all night without telling anyone. In the morning the '
    'garden was gone. There was only white, and one red mitten on the '
    'gatepost, waving.';

TextSpan _highlighted(String text, Set<String> words) => TextSpan(
  children: [
    for (final m in RegExp(r'[\w’]+|[^\w’]+').allMatches(text))
      words.contains(m[0])
          ? EvenEdgeWidgetSpan(
              text: TextSpan(text: m[0]),
              builder: (_, word) => Highlight(child: Text.rich(word)),
            )
          : TextSpan(text: m[0]),
  ],
);

WidgetSpan _indent(double size) => WidgetSpan(
  alignment: PlaceholderAlignment.baseline,
  baseline: TextBaseline.alphabetic,
  child: SizedBox(width: size * 1.5),
);

TextSpan _largeFirst(double size, String text) => TextSpan(
  children: [
    TextSpan(
      text: text.substring(0, 1),
      style: TextStyle(fontSize: size * 2, height: 1),
    ),
    TextSpan(text: text.substring(1)),
  ],
);

/// Every kind of text looked at while making this, by group.
final Map<String, List<Case>> cases = {
  'Books': [
    Case.text(
      'Short sentences',
      'Bo woke up. The bed was cold. The house was still. Where was Gran? Bo '
          'put on one boot. Then the other boot. Then a hat, just in case. Bo '
          'went out to look.',
    ),
    Case.text(
      'Speech',
      '“Is it far?” asked Pip.\n'
          '“Not very,” said the bear. “We go up the hill, and down the hill, '
          'and then we ask somebody.”\n'
          '“And if there is nobody?”\n'
          '“Then,” said the bear, “we shall have to be somebody.”',
    ),
    Case.text(
      'Exclamations',
      '“Stop!” cried the cook. “My soup! My lovely soup!” But the goose did '
          'not stop. Oh no! She ran right through the kitchen, out of the '
          'door and all the way down the street!',
    ),
    Case.text(
      'Very short paragraphs',
      'Goodnight, little owl.\n'
          'The moon is up and the wind has gone home.\n'
          'Sleep now. The whole wood is listening to you snore, and nobody '
          'minds a bit.',
    ),
    Case.text(
      'One long word',
      'Supercalifragilistic!\n'
          'She said it was a perfectly ordinary Kaleidoscopicatastrophe, and '
          'then she sat down on it.',
    ),
    Case.text(
      'Names and titles',
      'Mrs. Abernathy lived between Dr. Finch and old Mr. Van der Berg. On '
          'Sundays Anna Maria Lopez brought them plums from St. Mary Street, '
          'and Uncle Theo brought his trumpet.',
    ),
    Case.text(
      'Sounds',
      'Drip. Drip. Drip. Drip. The rain came in. Splash! Splash! Splash! went '
          'the boots. Clickety-clack, clickety-clack, clickety-clack went the '
          'train, and boom, boom, boom went Ollie’s heart.',
    ),
    Case.text(
      'Dashes',
      'She opened the box—slowly, slowly—and there it was—a very small—no, a '
          'very, very small elephant. It looked at her – and she looked at '
          'it – and then it sneezed.',
    ),
    Case.text(
      'Dots',
      'Tick… tock… tick… tock… The clock was the only one awake. And then… '
          'something… moved. “Hello…?” whispered Finn. “Is that you, or is '
          'it… the other one?”',
    ),
    Case.text(
      'Numbers and units',
      'The pumpkin weighed 312 kg and was 2.4 m wide. It took 14 men, 3 '
          'horses and 1 very cross goat to move it 50 metres. By 4 p.m. on '
          'May 12 they had moved it 20 cm.',
    ),
    Case(
      'Italic and bold',
      (_) => const TextSpan(
        children: [
          TextSpan(text: 'The sign said '),
          TextSpan(text: 'Do Not Feed the Dragon', style: _bold),
          TextSpan(text: ', but it did not say '),
          TextSpan(text: 'why', style: _italic),
          TextSpan(text: '. Lena read it again. She looked at her sandwich. '),
          TextSpan(text: 'Perhaps just the crust', style: _italic),
          TextSpan(text: ', she thought, and that was how it '),
          TextSpan(text: 'all', style: _bold),
          TextSpan(text: ' began.'),
        ],
      ),
    ),
    Case(
      'Highlighted words in a row',
      (_) => _highlighted(
        'The little brown fox jumped right over the sleepy old dog and landed, '
        'quite by accident, in the middle of a birthday party.',
        const {
          'little', 'brown', 'fox', 'jumped', 'sleepy', 'old', 'dog', //
          'birthday', 'party',
        },
      ),
    ),
    Case('Large first letter', (size) => _largeFirst(size, _snow)),
    Case(
      'Indented paragraphs',
      (size) => TextSpan(
        children: [
          _indent(size),
          _largeFirst(
            size,
            'Every boat in the harbour had a name, except one.',
          ),
          const TextSpan(text: '\n'),
          _indent(size),
          const TextSpan(
            text:
                '“That one is shy,” said the harbour master. “She will tell '
                'you when she is ready.”\n',
          ),
          _indent(size),
          const TextSpan(
            text:
                'So Nell sat on the wall every day after school and waited, '
                'and did not ask.',
          ),
        ],
      ),
    ),
  ],
  'Sizes': [
    Case.text('Text size × 1.3', _snow, scale: 1.3),
    Case.text('Text size × 1.6', _snow, scale: 1.6),
    Case.text('Text size × 2', _snow, scale: 2),
    Case.text('Text size × 0.8', _snow, scale: 0.8),
    Case.text('Tight lines', _snow, height: 1.15),
    Case.text('Loose lines', _snow, height: 2),
  ],
  'Difficult': [
    Case.text(
      'A short address',
      'Write to the owls at owls@example.org or look at example.org/owls '
          'before it gets dark, because after that they are out.',
    ),
    Case.text(
      'An address wider than the column',
      'The map is at https://example.org/maps/the-far-side-of-the-island/'
          'winter/north-shore?view=all and nobody has ever folded it back.\n'
          'The next paragraph does not mind. It is set as if nothing had '
          'happened up there, and ends properly.',
    ),
    Case.text(
      'Emoji',
      'We packed 🍎🍎🍎 for the horse, 🧀 for the mouse and nothing at all for '
          'the 🐊. The family 👩‍👩‍👧 next door waved 👋🏽 until we were quite '
          'out of sight 🌈.',
    ),
    Case.text(
      'With Chinese',
      'The paper boat said 小船 on one side and nothing on the other. She '
          'turned it over twice, to be sure.\n'
          'The second paragraph is in English only, so it is evened out as '
          'usual, without any fuss.',
    ),
    Case.text(
      'Chinese',
      '雪下了一整夜，谁也没有告诉。早上，花园不见了，只剩一片白，和门柱上一只红手套，在挥手。',
      plain: true,
    ),
    Case.text(
      'Right to left',
      'نزل الثلج طوال الليل دون أن يخبر أحدا. وفي الصباح اختفت الحديقة، ولم '
          'يبق سوى البياض وقفاز أحمر على البوابة.',
      direction: TextDirection.rtl,
      plain: true,
    ),
    Case.text(
      'French, German, Spanish',
      '« Où est passé le jardin ? » demanda Zoé. Il n’y avait plus que du '
          'blanc, et une moufle rouge sur le portail.\n'
          '„Wo ist der Garten geblieben?“, fragte Jürgen. Da war nur Weiß und '
          'ein roter Fäustling am Tor.\n'
          '¿Dónde está el jardín? ¡Había desaparecido! Solo quedaba un guante '
          'rojo en la puerta, saludando.',
    ),
    Case.text(
      'Empty paragraphs',
      '\nThe page began with nothing at all, which was a bold way to begin.'
          '\n\n\nThen came three lines, and then nothing again.\n\n',
    ),
    Case.text('One word', 'Goodnight.', plain: true),
    Case.text('Nothing', '', plain: true),
    Case.text(
      'Double spaces',
      'The typist  always pressed  the bar twice.  She said it gave  the '
          'words  somewhere to sit down.  Nobody  had the heart to stop her.',
    ),
    Case.text(
      'Lines broken by hand',
      'One for the road,\n'
          'two for the hill,\n'
          'three for the cat who is sitting there still,\n'
          'four for the bread that is warm on the sill.',
    ),
    Case.text(
      'Cut short with dots',
      _snow,
      maxLines: 2,
      width: 343,
      plain: true,
    ),
    Case.text('Centred', _snow, align: TextAlign.center, plain: true),
    Case.text('Right-aligned', _snow, align: TextAlign.right, plain: true),
    Case.text(
      'Narrower than a word',
      'An extraordinarily narrow column.',
      width: 60,
      plain: true,
    ),
  ],
};

/// A word with a yellow box around it.
class Highlight extends StatelessWidget {
  const Highlight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: -3,
        right: -3,
        top: 2,
        bottom: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x66f0b429),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ),
      child,
    ],
  );
}
