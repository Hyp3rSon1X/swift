// RUN: %target-swift-emit-silgen %s | %FileCheck %s

// A cast that Sema knows to succeed makes a do..catch exhaustive, so Sema
// doesn't check that the error can be thrown out of it. Don't try to convert it
// to the unrelated type that the enclosing function throws.
// https://github.com/swiftlang/swift/issues/92215

struct Inner: Error { var text: String }
struct Outer: Error { var text: String }
class InnerObject: Error {}
class OuterObject: Error {}

func inner() throws(Inner) {}
func innerObject() throws(InnerObject) {}

// CHECK-LABEL: sil hidden [ossa] @$s{{.*}}15unrelatedStructyy{{.*}}F :
// CHECK: checked_cast_addr_br {{.*}}Inner in {{.*}} to Inner in
// CHECK-NOT: init_existential
// CHECK: cond_fail {{.*}}, "exhaustive catch did not match"
// CHECK-NEXT: unreachable
// CHECK: } // end sil function
func unrelatedStruct() throws(Outer) {
  do {
    try inner()
  } catch let e as Inner {
    throw Outer(text: e.text)
  }
}

// CHECK-LABEL: sil hidden [ossa] @$s{{.*}}14unrelatedClassyy{{.*}}F :
// CHECK-NOT: upcast
// CHECK: cond_fail {{.*}}, "exhaustive catch did not match"
// CHECK-NEXT: unreachable
// CHECK: } // end sil function
func unrelatedClass() throws(OuterObject) {
  do {
    try innerObject()
  } catch is InnerObject {
    throw OuterObject()
  }
}

// The cast can still fail at run time (isolated conformances), so keep the
// rethrow where the destination takes the error.

// CHECK-LABEL: sil hidden [ossa] @$s{{.*}}8sameTypeyy{{.*}}F :
// CHECK-NOT: cond_fail
// CHECK: throw {{%[0-9]+}}
// CHECK: } // end sil function
func sameType() throws(Inner) {
  do {
    try inner()
  } catch let e as Inner {
    _ = e
  }
}

// CHECK-LABEL: sil hidden [ossa] @$s{{.*}}7untypedyy{{.*}}F :
// CHECK-NOT: cond_fail
// CHECK: throw {{%[0-9]+}}
// CHECK: } // end sil function
func untyped() throws {
  do {
    try inner()
  } catch let e as Inner {
    _ = e
  }
}
