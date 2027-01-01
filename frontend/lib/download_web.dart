import 'dart:typed_data';
import 'dart:html' as html;
void downloadBytes(Uint8List bytes,String name){
  final blob=html.Blob([bytes]);
  final url=html.Url.createObjectUrlFromBlob(blob);
  final a=html.AnchorElement(href:url)..download=name;
  html.document.body!.append(a);
  a.click();
  a.remove();
  html.Url.revokeObjectUrl(url);
}
