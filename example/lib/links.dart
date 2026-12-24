import 'dart:js_interop';

const repository = 'https://github.com/xcc3641/even_edge';
const package = 'https://pub.dev/packages/even_edge';
const goodRag = 'https://github.com/jeanxcrj/good-rag';

@JS('open')
external void _open(String url, String target, String features);

/// Opens [url] in a new tab.
void openPage(String url) => _open(url, '_blank', 'noopener');
