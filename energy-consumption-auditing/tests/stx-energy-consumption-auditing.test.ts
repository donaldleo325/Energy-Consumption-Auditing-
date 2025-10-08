import { describe, expect, it } from "vitest";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const consumer = accounts.get("wallet_1")!;
const provider = accounts.get("wallet_2")!;

describe("Energy Consumption Auditing Contract", () => {
  it("registers a new energy meter successfully", () => {
    const { result } = simnet.callPublicFn("energy-audit", "register-meter",
      [Cl.stringAscii("123 Main St"), Cl.stringAscii("residential")], consumer);
    expect(result).toBeOk(Cl.uint(1));
  });

  it("retrieves meter information correctly", () => {
    simnet.callPublicFn("energy-audit", "register-meter",
      [Cl.stringAscii("456 Oak Ave"), Cl.stringAscii("commercial")], consumer);
    const meter = simnet.callReadOnly("energy-audit", "get-meter", [Cl.uint(1)], consumer);
    expect(meter.result).toBeSome();
  });

  it("authorizes utility provider successfully", () => {
    const { result } = simnet.callPublicFn("energy-audit", "authorize-provider",
      [Cl.principal(provider)], deployer);
    expect(result).toBeOk(Cl.bool(true));
  });

  it("prevents unauthorized reading recording", () => {
    simnet.callPublicFn("energy-audit", "register-meter",
      [Cl.stringAscii("789 Elm St"), Cl.stringAscii("residential")], consumer);
    const { result } = simnet.callPublicFn("energy-audit", "record-reading",
      [Cl.uint(1), Cl.uint(100)], consumer);
    expect(result).toBeErr(Cl.uint(102));
  });

  it("records consumption reading with authorized provider", () => {
    simnet.callPublicFn("energy-audit", "register-meter",
      [Cl.stringAscii("321 Pine Rd"), Cl.stringAscii("industrial")], consumer);
    simnet.callPublicFn("energy-audit", "authorize-provider", [Cl.principal(provider)], deployer);
    const { result } = simnet.callPublicFn("energy-audit", "record-reading",
      [Cl.uint(1), Cl.uint(200)], provider);
    expect(result).toBeOk();
  });

  it("calculates billing amount correctly", () => {
    simnet.callPublicFn("energy-audit", "register-meter",
      [Cl.stringAscii("555 Maple Dr"), Cl.stringAscii("residential")], consumer);
    simnet.callPublicFn("energy-audit", "authorize-provider", [Cl.principal(provider)], deployer);
    const { result } = simnet.callPublicFn("energy-audit", "record-reading",
      [Cl.uint(1), Cl.uint(100)], provider);
    expect(result).toBeOk(Cl.tuple({ "reading-id": Cl.uint(1), "amount-due": Cl.uint(5000) }));
  });

  it("processes bill payment successfully", () => {
    simnet.callPublicFn("energy-audit", "register-meter",
      [Cl.stringAscii("777 Cedar Ln"), Cl.stringAscii("commercial")], consumer);
    simnet.callPublicFn("energy-audit", "authorize-provider", [Cl.principal(provider)], deployer);
    simnet.callPublicFn("energy-audit", "record-reading", [Cl.uint(1), Cl.uint(50)], provider);
    const { result } = simnet.callPublicFn("energy-audit", "pay-bill", [Cl.uint(1)], consumer);
    expect(result).toBeOk(Cl.uint(2500));
  });
});