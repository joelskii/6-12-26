	using { /Verse.org/SceneGraph }
	using { /Verse.org/Simulation }
	 
	# Manages multiple mesh_components on an entity to simulate changing materials
	# by toggling the visibility of pre-configured meshes.
	material_switcher_component := class<final_super>(component):
	 
	    # Assign all mesh_components from this entity in the UEFN editor.
	    # Each component should be pre-configured with a different material.
	    @editable
	    MeshVariants : []mesh_component = array{}
	 
	    # The index of the mesh variant currently being displayed.
	    var<private> CurrentIndex : int = 0
	 
	    # Called once when the simulation starts.
	    OnBeginSimulation<override>():void =
	        (super:)OnBeginSimulation()
	        # Ensure only the first mesh variant is visible at start.
	        SwitchToVariant(0)
	 
	    # Disables all mesh variants, then enables the one at the specified index.
	    SwitchToVariant<public>(Index : int):void =
	        # Guard against out-of-bounds index.
	        if (Index < 0 or Index >= MeshVariants.Length):
	            return
	 
	        # Disable all mesh components.
	        for (MeshComp : MeshVariants):
	            MeshComp.Disable()
	 
	        # Enable only the target mesh component.
	        if (TargetMesh := MeshVariants[Index]):
	            TargetMesh.Enable()
	            set CurrentIndex = Index