using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

public class Scene1Controller : RatAwareUI
{
    [SerializeField] private Button goToScene2Button;
    [SerializeField] private Text textCountCheese;

    protected override void OnStart()
    {
        if (goToScene2Button != null)
            goToScene2Button.onClick.AddListener(GoToScene2);

        if (CurrencyManager.Instance != null)
        {
            UpdateCheeseText(CurrencyManager.Instance.GetCheese());
            CurrencyManager.Instance.OnCheeseChanged += UpdateCheeseText;
        }

        // Проверяем состояние кнопки при старте
        UpdateAttackButtonState();

        // Вызываем бочку с задержкой, чтобы BarrelRewardController успел подписаться
        StartCoroutine(TriggerBarrelAfterDelay());
    }

    private System.Collections.IEnumerator TriggerBarrelAfterDelay()
    {
        yield return null; // Ждем один кадр, чтобы все Start() методы выполнились

        if (GameManager.Instance != null && GameManager.Instance.ShouldShowBarrel())
        {
            GameManager.Instance.TriggerBarrelReward();
        }
    }

    protected override void OnCleanup()
    {
        if (CurrencyManager.Instance != null)
            CurrencyManager.Instance.OnCheeseChanged -= UpdateCheeseText;
    }

    protected override void OnRatChanged(Rat rat)
    {
        UpdateAttackButtonState();
    }

    private void UpdateAttackButtonState()
    {
        if (goToScene2Button == null) return;
        if (RatManager.Instance == null) return;

        var rats = RatManager.Instance.GetAllRats();

        if (rats.Count == 0)
        {
            // Нет крыс - кнопка неактивна
            goToScene2Button.interactable = false;
            return;
        }

        goToScene2Button.interactable = RatManager.Instance.GetHealthyRatCount() > 0;
    }

    private void UpdateCheeseText(int count)
    {
        if (textCountCheese != null)
        {
            textCountCheese.text = count.ToString();
            GameLog.Log($"Scene1Controller.UpdateCheeseText: Обновлен текст сыра на {count}");
        }
        else
        {
            Debug.LogError("Scene1Controller.UpdateCheeseText: textCountCheese = NULL!");
        }
    }

    public void GoToScene2()
    {
        if (RatManager.Instance != null && RatManager.Instance.GetHealthyRatCount() > 0)
            SceneManager.LoadScene("StealGame");
    }
}