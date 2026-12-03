// Mission Testing Tools
// File: MTT.nut

class MTTControl extends SqRootScript
{

	// Methods

	function GetHKBinding(name)
	{
		return DarkUI.DescribeKeyBinding("script_ping Player,MTT," + name);
	}

	function FetchAndToggleOption(option, def = true, display = "")
	{
		local enable = IsDataSet(option) ? !GetData(option) : def;

		if (display.len() > 0)
			ShowStatusMessage(display + ": " + (enable ? "ON" : "OFF"));

		SetData(option, enable);

		return enable;
	}

	function ShowStatusMessage(msg)
	{
		if (Engine.ConfigIsDefined("mtt_enable_status_msg"))
			DarkUI.TextMessage(msg);
	}

	// Message Handlers

	function OnPing()
	{
		if (typeof message().data != "string" || typeof message().data2 != "string"
			|| message().data.tolower() != "mtt")
			return;

		switch (message().data2.tolower())
		{
			case "menu":
				DarkUI.TextMessage(
					"Mission Testing Tools\n\n"
					+ DarkUI.DescribeKeyBinding("flytoggle")
					+ " = Toggle Fly Mode\n"
					+ GetHKBinding("Physics")
					+ " = Toggle Physics Calculations\n"
					+ GetHKBinding("SuperSpeed")
					+ " = Toggle Increased Speed\n"
					+ GetHKBinding("GodMode")
					+ " = Toggle Invulnerability\n"
					+ GetHKBinding("LockCheat")
					+ " = Toggle LockCheat\n"
					+ GetHKBinding("SetHUD")
					+ " = Toggle HUD Display\n"
					+ GetHKBinding("InfFocus")
					+ " = Toggle Infinite Item Timeout\n"
					+ GetHKBinding("FreezeAI")
					+ " = Toggle Frozen AI\n"
					+ GetHKBinding("AIAware")
					+ " = Toggle Reduced AI Awareness\n"
					+ GetHKBinding("SetWeapAmount")
					+ " = Set Weapon Amount\n"
					+ GetHKBinding("SetItemAmount")
					+ " = Set Item Amount\n"
					+ GetHKBinding("Summon")
					+ " = Summon Object"
				);
				break;

			case "freezeai":
				local enable = FetchAndToggleOption("FreezeAI", true, "Frozen AI");

				// Freeze or unfreeze any valid AIs.
				foreach (obj in Object.GetAll(ObjID("Object"), eTraitQueryType.kTraitQueryAllDescendents))
				{
					if (obj > 0 && Property.Possessed(obj, "AI"))
					{
						local aiprop = Property.Get(obj, "AI", "Behavior set");
						if (0 == aiprop.len() || aiprop.tolower() == "null")
							continue;

						if (enable)
							AI.Freeze(obj, -1);
						else if (AI.IsFrozen(obj))
							AI.UnFreeze(obj);
					}
				}

				break;

			case "physics":
				// Enable or disable player physics.
				Debug.Command("physics");

				ShowStatusMessage("Toggled Physics");

				break;

			case "superspeed":
				local enable = FetchAndToggleOption("SuperSpeed", true, "Increased Speed");

				if (enable)
					// This corresponds to the effects of a standard speed potion.
					DrkInv.AddSpeedControl("MTTSpeedy", 1.75, 1.25);
				else
					DrkInv.RemoveSpeedControl("MTTSpeedy");

				break;

			case "godmode":
				local enable = FetchAndToggleOption("GodMode", true, "Invulnerability");

				if (enable)
					SetProperty("HitPoints", 0x7FFFFFFF);
				else if (HasProperty("MAX_HP"))
					SetProperty("HitPoints", GetProperty("MAX_HP"));

				break;

			case "lockcheat":
				local enable = FetchAndToggleOption("LockCheat", true, "Lock Cheat");

				Debug.Command(enable ? "set" : "unset", "LockCheat");

				break;

			case "sethud":
				local enable = FetchAndToggleOption("SetHUD", false, "HUD Display");

				// If enabled, fetch and store the initial value of the
				// "inv_status_height" configuration variable and set it to 0.
				// Otherwise, retrieve the stored value and set the
				// configuration variable accordingly.
				local height = 0.06;
				if (!enable)
				{
					local heightcfg = float_ref(0.06);
					Engine.ConfigGetFloat("inv_status_height", heightcfg);
					SetData("DefHeight", heightcfg.tofloat());

					height = 0.0;
				}
				else if (IsDataSet("DefHeight"))
					height = GetData("DefHeight");
				Debug.Command("set", "inv_status_height " + height);
				Debug.Command("inv_reset");

				break;

			case "inffocus":
				local enable = FetchAndToggleOption("InfFocus", true, "Infinite Item Timeout");

				// If disabled, fetch and store the initial value of the
				// "inv_item_timeout" configuration variable and set it to the
				// maximum.
				// Otherwise, retrieve the stored value and set the
				// configuration variable accordingly.
				local timeout = 15000;
				if (enable)
				{
					local timeoutcfg = int_ref(15000);
					Engine.ConfigGetInt("inv_item_timeout", timeoutcfg);
					SetData("DefTimeout", timeoutcfg.tointeger());

					timeout = 0x7FFFFFFF;
				}
				else if (IsDataSet("DefTimeout"))
					timeout = GetData("DefTimeout");
				Debug.Command("set", "inv_item_timeout " + timeout);
				Debug.Command("inv_reset");

				break;

			case "aiaware":
				local enable = FetchAndToggleOption("AIAware", true, "Reduced AI Awareness");

				local metaprop = ObjID("MTTLessAware");
				if (!metaprop)
					break;

				// Set the "Fungus" property and add or remove the metaproperty
				// to or from the player.
				SetProperty("Fungus", enable); // Needs to be set on the concrete.
				if (enable && !Object.HasMetaProperty(self, metaprop))
					Object.AddMetaProperty(self, metaprop);
				else if (!enable && Object.HasMetaProperty(self, metaprop))
					Object.RemoveMetaProperty(self, metaprop);

				break;

			case "setweapamount":
				local weapon = DarkUI.InvWeapon();
				if (weapon)
				{
					local amtcfg = int_ref(100);
					Engine.ConfigGetInt("mtt_set_weap_num", amtcfg);
					Property.SetSimple(weapon, "StackCount", amtcfg.tointeger());
				}
				break;

			case "setitemamount":
				local item = DarkUI.InvItem();
				if (item)
				{
					local amtcfg = int_ref(100);
					Engine.ConfigGetInt("mtt_set_item_num", amtcfg);
					Property.SetSimple(item, "StackCount", amtcfg.tointeger());
				}
				break;

			case "summon":
				local archcfg = string();
				Engine.ConfigGetRaw("mtt_summon_obj_name", archcfg);
				if (archcfg.tostring().len() > 0)
				{
					local arch = ObjID(archcfg);
					if (Object.Exists(arch) && arch < 0)
					{
						local obj = Object.Create(arch);
						Object.Teleport(obj, vector(5, 0, 0), vector(0), self);
					}
					else
						ShowStatusMessage("Error: " + archcfg + " isn't an archetype");
				}
				break;
		}
	}

	function OnDamage()
	{
		if (IsDataSet("GodMode") && GetData("GodMode"))
			SetProperty("HitPoints", 0x7FFFFFFF);
	}

}

