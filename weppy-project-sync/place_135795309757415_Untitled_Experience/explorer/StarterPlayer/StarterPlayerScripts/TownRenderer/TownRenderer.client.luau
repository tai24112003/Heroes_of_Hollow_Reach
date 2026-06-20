--!strict
-- TownRenderer: client-side hero avatar spawning, movement, and interpolation
-- Receives batched hero state updates from StateReplicator (TDD §11.2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Listens for HeroBatchUpdate remote events and interpolates hero positions.
-- RemoteEvent binding wired up once Remotes folder is populated.
