using UnityEngine;
using System;

public class GameManager : SingletonManager<GameManager>
{
    [Header("🎮 TEST MODE")]
    [Tooltip("ВКЛЮЧИТЬ = быстрое тестирование, ВЫКЛЮЧИТЬ = нормальная игра")]
    public bool TestMode = true;

    private int pendingCheeseReward = 0;
    private bool shouldShowBarrel = false;

    public event Action<int> OnBarrelRewardReady;

    [Header("Manager References")]
    [SerializeField] private GameObject currencyManagerPrefab;
    [SerializeField] private GameObject ratManagerPrefab;
    [SerializeField] private GameObject battleManagerPrefab;
    [SerializeField] private GameObject dailyChestManagerPrefab;
    [SerializeField] private GameObject arenaManagerPrefab;
    [SerializeField] private GameObject dungeonManagerPrefab;
    [SerializeField] private GameObject inventoryManagerPrefab;

    protected override void OnInitialize()
    {
        InitializeManagers();
    }

    private void InitializeManagers()
    {
        CreateManager<CurrencyManager>("CurrencyManager", currencyManagerPrefab);
        CreateManager<RatManager>("RatManager", ratManagerPrefab);
        CreateManager<BattleManager>("BattleManager", battleManagerPrefab);
        CreateManager<DailyChestManager>("DailyChestManager", dailyChestManagerPrefab);
        CreateManager<ArenaManager>("ArenaManager", arenaManagerPrefab);
        CreateManager<DungeonManager>("DungeonManager", dungeonManagerPrefab);
        CreateManager<InventoryManager>("InventoryManager", inventoryManagerPrefab);
    }

    private void CreateManager<T>(string name, GameObject prefab) where T : MonoBehaviour
    {
        var instance = FindObjectOfType<T>();
        if (instance != null) return;

        if (prefab != null)
        {
            Instantiate(prefab);
        }
        else
        {
            GameObject go = new GameObject(name);
            go.AddComponent<T>();
            DontDestroyOnLoad(go);
        }
    }

    // Старые методы для совместимости
    public void AddCheese(int amount)
    {
        if (CurrencyManager.Instance != null)
            CurrencyManager.Instance.AddCheese(amount);
    }

    public int GetCheeseCount()
    {
        if (CurrencyManager.Instance != null)
            return CurrencyManager.Instance.GetCheese();
        return 0;
    }

    public void SetPendingReward(int amount)
    {
        pendingCheeseReward = Mathf.Max(0, amount);
        shouldShowBarrel = pendingCheeseReward > 0;
        GameLog.Log($"GameManager.SetPendingReward: amount={amount}, shouldShowBarrel={shouldShowBarrel}");
    }

    public bool ShouldShowBarrel()
    {
        GameLog.Log($"GameManager.ShouldShowBarrel: {shouldShowBarrel}, reward={pendingCheeseReward}");
        return shouldShowBarrel;
    }

    public int GetPendingReward()
    {
        return pendingCheeseReward;
    }

    public void TriggerBarrelReward()
    {
        GameLog.Log($"GameManager.TriggerBarrelReward: shouldShowBarrel={shouldShowBarrel}, reward={pendingCheeseReward}");
        if (shouldShowBarrel)
        {
            OnBarrelRewardReady?.Invoke(pendingCheeseReward);
            shouldShowBarrel = false;
            GameLog.Log($"🎉 Бочка вызвана! Награда: {pendingCheeseReward} сыра");
        }
    }

    public void ClearPendingReward()
    {
        pendingCheeseReward = 0;
        shouldShowBarrel = false;
    }
}