import Testing

/// Skipped until local tenant binding exists.
/// Required assertions: docs/privacy/LOCAL_TENANT_BINDING_PLAN.md section 10.
/// These bodies stay empty so the stub does not exercise a store.
@Suite("Local tenant binding")
struct LocalTenantBindingTests {
    @Test(.disabled("Pending: a barcode stored for tenant A must not be returned for tenant B, and a mismatched context must refuse the read. See docs/privacy/LOCAL_TENANT_BINDING_PLAN.md section 10."))
    func crossTenantReadReturnsNothing() {}

    @Test(.disabled("Pending: a nil TenantContext must reject inventory, vendor, count-draft, and match writes, and leave the legacy file bytes unchanged. See docs/privacy/LOCAL_TENANT_BINDING_PLAN.md section 10."))
    func noTenantStateBlocksWrites() {}

    @Test(.disabled("Pending: switching from tenant A to tenant B must show only B's products, and switching back must restore A without B's rows. See docs/privacy/LOCAL_TENANT_BINDING_PLAN.md section 10."))
    func switchingTenantsIsolatesData() {}
}
