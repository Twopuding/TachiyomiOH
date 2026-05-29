import localUnitTest from './LocalUnit.test';
import webtoonDetectorTest from './WebtoonDetector.test';
import genreTagHelperTest from './GenreTagHelper.test';

export default function testsuite() {
  localUnitTest();
  webtoonDetectorTest();
  genreTagHelperTest();
}