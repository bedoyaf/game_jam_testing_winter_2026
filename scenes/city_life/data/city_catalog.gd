class_name CityCatalog
extends Resource
## Everything that lives and happens in the city. This is the file to fill with content.

@export var population: Array[PopulationEntry] = []
@export var incidents: Array[IncidentDefinition] = []


## Every kind of agent that can appear, in the same order on every client.
func all_definitions() -> Array[AgentDefinition]:
	var found: Array[AgentDefinition] = []
	for entry: PopulationEntry in population:
		if not found.has(entry.definition):
			found.append(entry.definition)
	for incident: IncidentDefinition in incidents:
		for role: IncidentRole in incident.roles:
			if role.definition != null and not found.has(role.definition):
				found.append(role.definition)
	return found
