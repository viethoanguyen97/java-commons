# common-libraries

Utility demonstrations. Note the package is `com.hovispace.javacommons.utilities`, not the module name.

- **Barcode4j:** `utilities.barcode4j.Barcode4jBarcodeGenerator` — UPCA, EAN13, Code128, PDF417.
- **ZXing:** `utilities.zxing.ZxingBarcodeGenerator` — barcode formats and QR codes.
- **Kryo:** `utilities.kryo` — `Person`, `OtherPerson`, `ComplexObject` serialization;
  `OtherPersonSerializer` is a custom serializer.
- **Guava:** tests only (`utilities.guava`): cache loader, preconditions, ranges, range sets and maps.

Kryo prints `sun.misc.Unsafe` deprecation warnings on JDK 25; they are expected.
