export function openUart(device: string, baudRate: number): boolean;
export function closeUart(): void;
export function writeData(data: Uint8Array): boolean;
export function readData(timeoutMs?: number): Uint8Array;