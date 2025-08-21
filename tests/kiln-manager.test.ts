import { describe, it, expect, beforeEach } from "vitest"

describe("Kiln Manager Contract Tests", () => {
  let contractState = {}
  let nextKilnId = 1
  let nextFiringId = 1
  let currentBlock = 1000
  
  beforeEach(() => {
    contractState = {
      kilns: new Map(),
      firings: new Map(),
      temperatureLogs: new Map(),
    }
    nextKilnId = 1
    nextFiringId = 1
    currentBlock = 1000
  })
  
  // Mock contract functions for testing
  const mockRegisterKiln = (name, maxTemp, capacity, sender) => {
    if (!name || name.length === 0) return { err: 102 }
    if (maxTemp <= 0 || maxTemp > 1400) return { err: 102 }
    if (capacity <= 0) return { err: 102 }
    
    const kilnId = nextKilnId++
    contractState.kilns.set(kilnId, {
      owner: sender,
      name,
      maxTemperature: maxTemp,
      capacity,
      status: "available",
      createdAt: currentBlock,
    })
    return { ok: kilnId }
  }
  
  const mockScheduleFiring = (kilnId, temperature, duration, description, sender) => {
    if (temperature <= 0 || temperature > 1400) return { err: 102 }
    if (duration <= 0 || duration > 72) return { err: 102 }
    
    const kiln = contractState.kilns.get(kilnId)
    if (!kiln) return { err: 101 }
    if (temperature > kiln.maxTemperature) return { err: 102 }
    if (kiln.status !== "available") return { err: 104 }
    
    const firingId = nextFiringId++
    const cost = 1000000 * (temperature / 100) * duration
    
    contractState.firings.set(firingId, {
      kilnId,
      owner: sender,
      temperature,
      duration,
      description,
      status: "scheduled",
      startTime: null,
      endTime: null,
      cost,
      createdAt: currentBlock,
    })
    
    kiln.status = "scheduled"
    return { ok: firingId }
  }
  
  describe("Kiln Registration", () => {
    it("should register a new kiln successfully", () => {
      const result = mockRegisterKiln("Test Kiln", 1200, 50, "artist1")
      expect(result.ok).toBe(1)
      
      const kiln = contractState.kilns.get(1)
      expect(kiln.name).toBe("Test Kiln")
      expect(kiln.maxTemperature).toBe(1200)
      expect(kiln.capacity).toBe(50)
      expect(kiln.status).toBe("available")
    })
    
    it("should reject kiln with invalid name", () => {
      const result = mockRegisterKiln("", 1200, 50, "artist1")
      expect(result.err).toBe(102)
    })
    
    it("should reject kiln with invalid temperature", () => {
      const result = mockRegisterKiln("Test Kiln", 1500, 50, "artist1")
      expect(result.err).toBe(102)
    })
    
    it("should reject kiln with zero capacity", () => {
      const result = mockRegisterKiln("Test Kiln", 1200, 0, "artist1")
      expect(result.err).toBe(102)
    })
  })
  
  describe("Firing Scheduling", () => {
    beforeEach(() => {
      mockRegisterKiln("Test Kiln", 1200, 50, "artist1")
    })
    
    it("should schedule firing successfully", () => {
      const result = mockScheduleFiring(1, 1000, 8, "Bisque firing", "artist1")
      expect(result.ok).toBe(1)
      
      const firing = contractState.firings.get(1)
      expect(firing.temperature).toBe(1000)
      expect(firing.duration).toBe(8)
      expect(firing.status).toBe("scheduled")
    })
    
    it("should reject firing with invalid temperature", () => {
      const result = mockScheduleFiring(1, 1500, 8, "Test firing", "artist1")
      expect(result.err).toBe(102)
    })
    
    it("should reject firing exceeding kiln max temperature", () => {
      const result = mockScheduleFiring(1, 1300, 8, "Test firing", "artist1")
      expect(result.err).toBe(102)
    })
    
    it("should reject firing with invalid duration", () => {
      const result = mockScheduleFiring(1, 1000, 80, "Test firing", "artist1")
      expect(result.err).toBe(102)
    })
    
    it("should reject firing on non-existent kiln", () => {
      const result = mockScheduleFiring(999, 1000, 8, "Test firing", "artist1")
      expect(result.err).toBe(101)
    })
  })
  
  describe("Cost Calculation", () => {
    it("should calculate firing cost correctly", () => {
      mockRegisterKiln("Test Kiln", 1200, 50, "artist1")
      const result = mockScheduleFiring(1, 1000, 8, "Test firing", "artist1")
      
      const firing = contractState.firings.get(result.ok)
      const expectedCost = 1000000 * (1000 / 100) * 8
      expect(firing.cost).toBe(expectedCost)
    })
  })
  
  describe("Temperature Validation", () => {
    
    it("should reject invalid temperatures", () => {
      mockRegisterKiln("Test Kiln", 1200, 50, "artist1")
      const invalidTemps = [0, -100, 1401, 2000]
      invalidTemps.forEach((temp) => {
        const result = mockScheduleFiring(1, temp, 8, "Test", "artist1")
        expect(result.err).toBe(102)
      })
    })
  })
})
