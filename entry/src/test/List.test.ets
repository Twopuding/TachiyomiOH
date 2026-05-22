import localUnitTest from './LocalUnit.test';
import webtoonDetectorTest from './WebtoonDetector.test';

export default function testsuite() {
  localUnitTest();
  webtoonDetectorTest();
}