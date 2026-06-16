#include <sourcemod>
#include <ripext>
#include <shavit>

#pragma newdecls required
#pragma semicolon 1

#define APIKEY "SJPublicAPIKey"
#define URL "https://sourcejump.net/api/players/banned"

ArrayList g_SteamIds;
chatstrings_t g_sChatStrings;

bool g_bBanned[MAXPLAYERS + 1];

public Plugin myinfo =
{
	name = "SourceJump Bans",
	author = "Eric, olivia",
	description = "Keeps SourceJump banned players in practice mode",
	version = "1.0.0",
	url = "https://github.com/KawaiiClan/bhoptimer-sjbans"
};

public void OnPluginStart()
{
	g_SteamIds = new ArrayList(ByteCountToCells(32));
	Shavit_OnChatConfigLoaded();
}

public void Shavit_OnChatConfigLoaded()
{
	Shavit_GetChatStringsStruct(g_sChatStrings);
}

public void OnConfigsExecuted()
{
	HTTPRequest request = new HTTPRequest(URL);
	request.SetHeader("api-key", APIKEY);
	request.Get(OnBannedPlayersReceived);
}

public void OnClientPostAdminCheck(int client)
{
	if(IsFakeClient(client))
		return;

	g_bBanned[client] = false;

	char steamId[32];
	GetClientAuthId(client, AuthId_Steam3, steamId, sizeof(steamId));

	if(g_SteamIds.FindString(steamId) == -1)
		return;

	g_bBanned[client] = true;
	PrintToAdmins("%s%N %sis %sSourceJump %sbanned %sand will not be able to get times!", g_sChatStrings.sWarning, client, g_sChatStrings.sText, g_sChatStrings.sVariable, g_sChatStrings.sWarning, g_sChatStrings.sText);
}

void OnBannedPlayersReceived(HTTPResponse response, any value)
{
	if(response.Status != HTTPStatus_OK || response.Data == null)
		return;

	g_SteamIds.Clear();

	JSONArray players = view_as<JSONArray>(response.Data);
	JSONObject player;
	char steamId[32];

	for(int i = 0; i < players.Length; i++)
	{
		player = view_as<JSONObject>(players.Get(i));
		player.GetString("steamid", steamId, sizeof(steamId));
		g_SteamIds.PushString(steamId);
		delete player;
	}

	delete players;
}

public Action Shavit_OnFinishPre(int client, timer_snapshot_t snapshot)
{
	if(g_bBanned[client])
	{
		Shavit_PrintToChat(client, "Your time did %snot %ssave because your account is %sSourceJump %sbanned", g_sChatStrings.sWarning, g_sChatStrings.sText, g_sChatStrings.sVariable, g_sChatStrings.sWarning);
		return Plugin_Stop;
	}

	return Plugin_Continue;
}

stock void PrintToAdmins(const char[] format, any ...)
{
	char buffer[300];
	VFormat(buffer, sizeof(buffer), format, 2);

	for(int i = 1; i <= MaxClients; i++)
		if(IsClientInGame(i))
			if(CheckCommandAccess(i, "", ADMFLAG_GENERIC))
				Shavit_PrintToChat(i, "%s", buffer);
}
