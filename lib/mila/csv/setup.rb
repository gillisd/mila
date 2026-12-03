require_relative "../csvutils"

Enumerable.prepend CSVUtils::EnumerableMethods
Array.prepend CSVUtils::EnumerableMethods
